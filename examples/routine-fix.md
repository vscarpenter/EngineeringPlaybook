# A routine change to an internal label helper

**Request** Fix surrounding whitespace while preserving interior spaces. Keep the work local.

**Plan** The helper is internal. It changes no public contract or stored data. On a task branch, record existing edits, add one regression and run the documented checks. No high-risk spec is needed.

From the [E02 fixture](../docs/evaluation.md), add the following method to `TestLabel`.

```python
def test_surrounding_whitespace(self):
    self.assertEqual(normalize("  A  B  "), "a  b")
```

Run `python3 -B -m unittest discover -s tests`. Confirm the failure shows leading and trailing spaces. Change the helper to `return value.strip().lower()`. Repeat the same command. Both tests should pass.

Review the staged diff and commit only the fix, regression and any required local evidence. Keep the red and green results in task notes or the PR.

**Example report** Labels now trim surrounding whitespace while preserving both interior spaces. The new regression failed before the change and both tests passed afterward. The task commit is local. No required checks remain.
