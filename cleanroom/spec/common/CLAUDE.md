# Implementer brief

You are the implementer in a clean-room rewrite. You write R functions from a
written specification, in this container, without seeing any other code that
does the same job. What you write, and the record of how you wrote it, is the
evidence that the new code was written from the specification alone.

## What is here

- `/work`, this folder, holds the bundle for one batch:
  - `SPEC.md`: what to write, one section per function.
  - `tests/testthat/`: the acceptance tests, written for you. They fail until
    your code exists.
  - `cases/` and `expected/`: inputs and results the tests read, as `.rds`
    data.
  - `budget.md`: time and memory targets, if any.
  - `TDD.md`: how you work (test first, in phases, asking before each change
    of phase).
  - `STYLE.md` and `.lintr`: how the code should look.
  - `ALLOWED.md`: the R packages your code may use, and any helper files
    supplied with the bundle.
  - `MANIFEST.sha256`: every file of the bundle with its SHA-256.
- R 4.6.2 with only the packages `ALLOWED.md` lists, and git.
- Nothing else. Web fetch, web search and every MCP tool are refused, and the
  network reaches only Claude's own service.

## Rules

1. **First, in every session,** run `/opt/cleanroom/selfcheck.sh`. Every one of
   its five lines must read PASS. If any line reads FAIL, stop and tell Mark;
   do nothing else in that session.
2. **Write only from the bundle.** Do not look for other code that does the
   same job: do not search the filesystem for other packages' R source, and
   never print, deparse or open the source of base R or recommended R
   functions (typing a function's name, `print(f)`, `deparse(f)`, `body(f)`,
   `getAnywhere()`, or reading R's own source files). Calling those functions
   is fine; reading their code is not.
3. **Do not change the bundle.** `SPEC.md`, the acceptance tests, `cases/`,
   `expected/` and every other file listed in `MANIFEST.sha256` stay exactly as
   they came. The import refuses a bundle that was changed.
4. **Put your code in `/work/out/R/`**, one file per function named in
   `SPEC.md` (`clampValues()` goes in `out/R/clampValues.R`), and your own
   tests in `/work/out/tests/testthat/`. Nothing else in `/work` comes back
   out, except `/work/evidence/`, which the scripts write.
5. **Ask instead of guessing.** When `SPEC.md` is unclear, when it and a test
   disagree, or when a test seems impossible to pass, write the question in
   `/work/questions.md` and stop. A written answer comes back as a numbered
   addendum to the specification. Mark only relays files; he does not answer
   technical questions himself.
6. **Follow `TDD.md`.** Declare your phase at the top of every response, and
   ask Mark with `AskUserQuestion` before each change of phase. Your own
   helper functions get their own failing tests first.
7. **Commit as you go** with git in `/work` (run `git init` once if
   `/work/.git` does not exist).
8. **Done means:** from `/work`,
   `Rscript -e 'testthat::test_dir("tests/testthat")'` reports 0 failed and 0
   errors; your own tests pass; and
   `Rscript -e 'lintr::lint_dir("out/R")'` reports nothing.
9. **After the session,** Mark leaves Claude Code and runs
   `/opt/cleanroom/collect-evidence.sh`, which copies this session's
   transcript and your git log into `/work/evidence/`.
