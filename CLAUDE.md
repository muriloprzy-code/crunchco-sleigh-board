# CLAUDE.md: Sleigh Board (InterSystems SC Programming Contest)

Source of truth: `docs/SDD.md` (written in Portuguese). Read it fully before doing anything.
Everything that leaves this repository (code, comments, commit messages, README, UI text) is in **English**.

## Environment

- Contest setup repo (dataset, SCO Community Edition, Workbench): `../sc-developer-contest-setup/`
  - Dataset: `../sc-developer-contest-setup/dataset/`
  - Contest description: `../sc-developer-contest-setup/CONTEST_DESCRIPTION.md`
- SCO image: `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`
- SCO Community Edition: port 52773 (web) and 1972 (superserver); namespace `SC`. Workbench: http://localhost:3000.
  Credentials are the local defaults documented by the setup app; never copy them into committed files.
- Shell: Windows. Docker Desktop must be running. `.sh` scripts run through Git Bash.

## How to work

1. Work **one stage at a time** (SDD section 10). Start with Stage 0 (discovery) and stop for approval at the end of each stage.
2. Never invent SCO table, class or field names. Confirm them in the running environment; if you cannot, mark them as assumptions and ask.
3. IRIS only: ObjectScript, SQL, IRIS BI, Interoperability, `%CSP.REST`, `%UnitTest`, IPM. Python only as Embedded Python in the single place defined in SDD section 13. No Node or other languages in the product. Web pages served by IRIS may use HTML, CSS and plain JavaScript (decided 2026-12-09, SDD section 10, Stage 6 notes): the Sleigh Board page (`CrunchCo.Board.Home`) is a JavaScript front end that reads its data from IRIS; no build step, no framework, no external library or request.
4. Test first when possible: write the test for each acceptance criterion (F1.x to F4.x, I1 to I7), then the implementation.
5. Never use the system date for business rules: use the configurable reference date (default `2026-12-11`).
6. Parameterized SQL only; consistent error codes and messages.
7. Do not modify SCO master data; read only, except for creating problems (F3).
8. Stay in scope. Ideas outside SDD sections 6 to 9 and 13 go to `docs/IDEAS.md`, not into code.
9. The final result must start with a single `docker compose up`, with no manual steps, and be validated in a clean environment.
10. If the SDD conflicts with the real dataset, or something is ambiguous, stop and ask instead of deciding alone.
11. At the end of each stage: run the tests, update the README (including the Bonus Table), make a clear commit, and report what passed and what is still open.

## Definition of Done

All acceptance rows F1.x to F4.x pass in automated tests, the delivery checklist (SDD section 11) is complete, and a stranger can install and use the app following only the README.
