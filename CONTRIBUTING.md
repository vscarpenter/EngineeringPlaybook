# Contributing

This repository contains Markdown operating rules, modular Claude Code hook scripts, starter skills and subagents, worked examples, and a standalone HTML explainer. Read `AGENTS.md` before changing the kit.

Run the local checks with a POSIX shell, Bash, jq, and Python 3:

```bash
bash tests/test_hooks.sh
python3 -m unittest discover -s tests -p 'test_*.py'
git diff --check
```

For a hook change, also run `HOOK_SH=bash bash tests/test_hooks.sh` and `HOOK_SH=dash bash tests/test_hooks.sh`. The tests use disposable fixtures and stub tools; they do not install packages or call live services. CI runs these checks on macOS and Linux.

The document tests check shared contracts, routing, and examples. They supplement independent review; they cannot establish that an agent will interpret every sentence correctly. Installation changes also need fresh-agent dry runs against clean and previously configured fixture repositories.

Open `docs/explainer.html` in a browser after changing it. Check its links, keyboard-operated tabs, narrow layout, and agreement with the reference. There is no application build, package install, or separate compiler/linter for this kit.

Keep executable hooks in `.claude/settings.json` and `.claude/hooks/*.sh` (with optional stack recipes in `examples/hooks/`), and link there from examples. Keep the core, reference, installation guide, and explainer consistent. Publish changes through a focused pull request with verification evidence.

## Verify integrations

Use a checkout with history through `00b08d7` for the [legacy upgrade fixture](docs/evaluation.md). The offline suite runs the settings wrappers against synthetic events. Also exercise a fresh Claude session when changing dispatch. Run `python3 -B tests/verify_rust_offline.py` with a prepared Cargo toolchain for the separate Linux integration check. It uses a local path dependency. Use independent network isolation when evaluating arbitrary projects.

Both workflows use simple one-line `uses: owner/repo[/directory]@SHA` entries. The offline suite checks that syntax. For any changed pin, compare the workflow diff with the output of `python3 -B tests/check_action_pins.py`. Inspect unfamiliar syntax manually. From a trusted checkout run `python3 -B tests/check_action_pins.py --verify` with each changed literal reference as a separate quoted argument. With no references it checks both workflows in that checkout. This reads public GitHub commit and action metadata without credentials or deployment permissions. It never runs the referenced action.

Record the references, date and results in review evidence. Invalid references fail. Timeouts, rate limits or other unavailable evidence leave review pending until verified. Resolution alone says nothing about the safety of an action. Review the upstream changes separately.
