# C1 headless invariant tests

The deliverable suite is in [`repo/tests/`](repo/tests/README.md). Copy it into
the game author's project without replacing any gameplay source.

```sh
bash docs/research/invariant_tests/repo/tests/run.sh
```

For a project that already contains the copied directory, use `bash tests/run.sh`.
The suite is deterministic, needs no display and exits 1 on any failed check.
The suite README explains each test, guards, fixtures and contract assumptions.

- [`RESULTS_on_main.md`](RESULTS_on_main.md): baseline findings and coverage gaps.
- [`RESULTS_on_main.log`](RESULTS_on_main.log): complete before-results transcript.
- [`baseline_console.log`](baseline_console.log): ordinary three-second game run,
  independently reproducing the renderer's shutdown diagnostics.
- [`fixture_validation.log`](fixture_validation.log): valid nested-graft fixtures.

All work is confined to this assignment directory. The clone's tracked non-test
files are unchanged; no commit was created. The baseline is pinned to commit
`6c65ef4814973b294aadecee5bd44d404d3f1c74` rather than a moving remote branch.
