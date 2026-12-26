"""Test-only state model. One endpoint, integer clock and synthetic inputs."""

from contextlib import closing
import json
from pathlib import Path
import sqlite3

WINDOW = 24 * 60 * 60


class Gateway:
    def __init__(self) -> None:
        self.calls = 0
        self.accepted: dict[int, int] = {}
        self.available = True
        self.after_accept = lambda: None

    def charge(self, operation: int) -> int:
        self.calls += 1
        if not self.available:
            raise TimeoutError
        receipt = self.accepted.setdefault(operation, self.calls)
        self.after_accept()
        return receipt


class Charges:
    def __init__(self, db: Path, provider: Gateway) -> None:
        self.db = db
        self.provider = provider
        with closing(sqlite3.connect(db)) as conn:
            conn.execute('''CREATE TABLE IF NOT EXISTS operations (
                id INTEGER PRIMARY KEY, account TEXT, endpoint TEXT, client_key TEXT,
                payload TEXT, completed INTEGER, receipt INTEGER,
                UNIQUE(account, endpoint, client_key))''')

    def submit(self, account: str, key: str | None, body: dict, now: int) -> tuple:
        if not key or len(key) > 128 or not key.isascii() or not key.isprintable():
            return 400, 'invalid'
        identity = (account, '/v1/charges', key)
        payload = json.dumps(body, sort_keys=True, allow_nan=False)
        with closing(sqlite3.connect(self.db)) as conn, conn:
            inserted = conn.execute('''INSERT INTO operations(account, endpoint, client_key, payload)
                VALUES (?,?,?,?) ON CONFLICT(account,endpoint,client_key) DO NOTHING''',
                                    (*identity, payload))
            if not inserted.rowcount:
                return self.replay(conn, identity, payload, now)
            operation = inserted.lastrowid

        # Commit the reservation before contacting the simulated provider.
        # Unexpected interruptions leave the reservation visible after restart.
        try:
            receipt = self.provider.charge(operation)
        except (ConnectionError, TimeoutError):
            return 202, 'pending'
        self.complete(operation, receipt, now)
        return 201, receipt

    @staticmethod
    def replay(conn: sqlite3.Connection, identity: tuple, payload: str, now: int) -> tuple:
        original, done, receipt = conn.execute('''SELECT payload, completed, receipt
            FROM operations WHERE account=? AND endpoint=? AND client_key=?''', identity).fetchone()
        if done is not None and now >= done + WINDOW:
            return 409, 'expired'
        if original != payload:
            return 409, 'conflict'
        return (202, 'pending') if done is None else (201, receipt)

    def complete(self, operation: int, receipt: int, now: int) -> None:
        with closing(sqlite3.connect(self.db)) as conn, conn:
            conn.execute('''UPDATE operations SET completed=?, receipt=?
                         WHERE id=? AND completed IS NULL''', (now, receipt, operation))

    def reconcile(self, now: int) -> None:
        for operation, receipt in self.provider.accepted.items():
            self.complete(operation, receipt, now)

    def cleanup(self, now: int) -> None:
        with closing(sqlite3.connect(self.db)) as conn, conn:
            conn.execute('''UPDATE operations SET payload=NULL, receipt=NULL
                         WHERE completed<=?''', (now - WINDOW,))

    def records(self) -> list[tuple]:
        with closing(sqlite3.connect(self.db)) as conn:
            return conn.execute('SELECT * FROM operations ORDER BY id').fetchall()
