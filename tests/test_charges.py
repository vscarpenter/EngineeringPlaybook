"""Exercise the illustrative contract with synthetic records only."""

from concurrent.futures import ThreadPoolExecutor
from contextlib import closing
from pathlib import Path
import json
import re
import sqlite3
from tempfile import TemporaryDirectory
from threading import Event
import unittest

from charge_fixture import Charges, Gateway, WINDOW

EXAMPLES = Path(__file__).resolve().parents[1] / 'examples'


def validate_evidence(spec: str, handoff: str) -> None:
    criteria = re.findall(r'^\| (P\d+) \|', spec, re.M)
    rows = re.findall(r'^\| (P\d+) \| ([^|]+) \| ([^|]+) \|$', handoff, re.M)
    if not criteria or len(criteria) != len(set(criteria)):
        raise ValueError('missing or duplicate criteria')
    if sorted(criteria) != sorted(key for key, _, _ in rows):
        raise ValueError('incomplete evidence')
    for _, state, evidence in rows:
        if not evidence.strip() or state not in ('Observed', 'Pending'):
            raise ValueError('missing result')
        if state == 'Pending' and 'Status: pending' not in handoff:
            raise ValueError('open decision marked complete')


class ChargeTests(unittest.TestCase):
    def setUp(self) -> None:
        folder = TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.db = Path(folder.name) / 'operations.db'
        self.provider = Gateway()
        self.app = Charges(self.db, self.provider)
        self.body = {'amount': 40, 'currency': 'USD'}

    def submit(self, *, key: str | None = 'k', account: str = 'a',
               body: dict | None = None, now: int = 0) -> tuple:
        return self.app.submit(account, key, self.body if body is None else body, now)

    def test_charge_key_validation_and_scope(self) -> None:
        for key in (None, '', 'x' * 129, '\n', 'é'):
            self.assertEqual(self.submit(key=key)[0], 400)
        self.assertEqual(self.provider.calls, 0)
        self.assertNotEqual(self.submit(), self.submit(account='b'))
        self.assertEqual(self.provider.calls, 2)

    def test_replay_and_payload_conflict(self) -> None:
        result = self.submit()
        self.assertEqual(result[0], 201)
        self.assertEqual(self.submit(body=dict(reversed(self.body.items()))), result)
        self.assertEqual(self.submit(body={'amount': 99})[0], 409)
        self.assertEqual(self.provider.calls, 1)

    def test_concurrent_reservations(self) -> None:
        entered, resume = Event(), Event()

        def wait_for_duplicate() -> None:
            entered.set()
            self.assertTrue(resume.wait(5))

        self.provider.after_accept = wait_for_duplicate
        with ThreadPoolExecutor(max_workers=1) as pool:
            first = pool.submit(self.submit)
            try:
                self.assertTrue(entered.wait(5))
                self.assertEqual(self.submit()[0], 202)
            finally:
                resume.set()
            self.assertEqual(first.result()[0], 201)
        self.assertEqual(self.provider.calls, 1)

    def test_accepted_charge_lost_response_then_restart(self) -> None:
        for index, failure in enumerate((TimeoutError, ConnectionError, RuntimeError), 1):
            with self.subTest(failure=failure):
                def interrupt() -> None:
                    raise failure('lost reply, upstream 5xx or process interruption')

                self.provider.after_accept = interrupt
                if failure is RuntimeError:
                    with self.assertRaises(RuntimeError):
                        self.submit(key=str(index))
                else:
                    self.assertEqual(self.submit(key=str(index))[0], 202)
                self.app = Charges(self.db, self.provider)
                self.assertEqual(self.submit(key=str(index))[0], 202)
                self.app.reconcile(5)
                self.assertEqual(self.submit(key=str(index)), (201, index))
                self.assertEqual(self.provider.calls, index)

    def test_unknown_outcome_stays_pending(self) -> None:
        self.provider.available = False
        self.assertEqual(self.submit()[0], 202)
        self.app.reconcile(WINDOW)
        self.app.cleanup(WINDOW + 1)
        self.assertEqual(self.submit(now=WINDOW + 1)[0], 202)
        self.assertEqual(self.provider.calls, 1)

    def test_replay_boundary_is_independent_of_cleanup(self) -> None:
        for clean in (False, True):
            key = str(clean)
            result = self.submit(key=key, now=5)
            for tick, expected in ((4, result), (5, (409, 'expired')), (6, (409, 'expired'))):
                if clean:
                    self.app.cleanup(WINDOW + tick)
                self.assertEqual(self.submit(key=key, now=WINDOW + tick), expected)
        self.assertEqual(self.provider.calls, 2)

    def test_rollback_preserves_pending_and_replay_records(self) -> None:
        result = self.submit()
        self.provider.available = False
        pending = self.submit(key='pending')
        before = self.app.records()

        def check_readers(conn: sqlite3.Connection) -> None:
            rows = self.app.records()
            self.assertEqual(rows, before)
            self.assertEqual(len(rows), 2)
            # Pre-index reader uses the original public identity and receipt columns.
            old = conn.execute("""SELECT client_key, completed, receipt FROM operations
                WHERE account=? AND endpoint=? ORDER BY client_key""",
                               ('a', '/v1/charges')).fetchall()
            self.assertEqual(old, [('k', 0, result[1]), ('pending', None, None)])
            self.assertEqual(self.submit(), result)
            self.assertEqual(self.submit(key='pending'), pending)
            self.assertEqual(self.provider.calls, 2)
            self.assertEqual(self.provider.accepted, {rows[0][0]: result[1]})
            total = sum(json.loads(row[4])['amount'] for row in rows
                        if row[0] in self.provider.accepted)
            self.assertEqual(total, 40)

        with closing(sqlite3.connect(self.db)) as conn:
            check_readers(conn)
            conn.execute('CREATE INDEX retention ON operations(completed)')
            check_readers(conn)
            conn.execute('DROP INDEX retention')
            self.app = Charges(self.db, self.provider)
            check_readers(conn)

    def test_example_criteria_have_matching_evidence(self) -> None:
        spec = (EXAMPLES / 'spec.md').read_text()
        handoff = (EXAMPLES / 'todo.md').read_text()
        validate_evidence(spec, handoff)
        for invalid in (re.sub(r'^\| P7 .*$', '', handoff, flags=re.M),
                        handoff.replace('P7', 'P1'), handoff.replace('P7', 'P99'),
                        handoff.replace('Status: pending', 'Status: complete')):
            with self.assertRaises(ValueError):
                validate_evidence(spec, invalid)
