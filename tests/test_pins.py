"""Pin validation is offline here. The release check reads metadata only."""

import unittest
from unittest.mock import Mock

from check_action_pins import pins, resolve, Invalid, Pending

SHA = 'a' * 40
USE = 'example/job/setup@' + SHA


class PinTests(unittest.TestCase):
    def test_workflows_use_full_commits(self) -> None:
        self.assertTrue(pins())
        with self.assertRaises(Invalid):
            pins([' - uses: example/job@main'])

    def test_action_pin_resolution(self) -> None:
        for filename in ('action.yml', 'action.yaml'):
            api = Mock(side_effect=[{'sha': SHA}] + ([None] if filename.endswith('yaml') else [])
                       + [{'type': 'file'}])
            resolve(USE, api)
            self.assertEqual(api.call_args_list[0].args[0], f'/repos/example/job/commits/{SHA}')
            self.assertEqual(api.call_args.args[0],
                             f'/repos/example/job/contents/setup/{filename}?ref={SHA}')

    def test_unknown_revisions_and_missing_metadata_fail(self) -> None:
        for replies in ([None], [{'sha': 'b' * 40}], [{'sha': SHA}, None, None]):
            with self.subTest(replies=replies), self.assertRaises(Invalid):
                resolve(USE, Mock(side_effect=replies))

    def test_unavailable_metadata_remains_pending(self) -> None:
        for problem in (TimeoutError(), Pending('rate limited')):
            with self.assertRaises(Pending):
                resolve(USE, Mock(side_effect=problem))

    def test_unsupported_syntax_requires_review(self) -> None:
        for line in ('- uses: example/job/../other@' + SHA, '- uses: ${{ inputs.ref }}',
                     ' - {uses: example/job@main}'):
            with self.subTest(line=line), self.assertRaises(Invalid):
                pins([line])
