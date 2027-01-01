# GitHub Actions Workflows

| Workflow              | File                      | Runs on                          | Does                                                                |
| --------------------- | ------------------------- | -------------------------------- | ------------------------------------------------------------------- |
| Simple Tests          | `simple-tests.yml`        | PRs and pushes to `main`, manual | Format check and PHPUnit; on a push to `main`, also deploys         |
| Comprehensive Testing | `comprehensive-tests.yml` | Nightly (2:00 UTC), manual       | PHPUnit, coverage and quality-gate reports                          |
| WordPress Version Pin | `wp-version-pin.yml`      | Nightly (1:30 UTC), manual       | Opens a PR when production's WordPress moves; keeps schedules alive |
| Deploy via SSH        | `deploy.yml`              | Pushes to `main`, manual         | PHPUnit, then rsyncs the theme to production                        |

"Format Check" and "Unit Tests" from Simple Tests are the checks `main` requires.

WordPress Version Pin is explained in the root
[README](../../README.md#the-wordpress-version-under-test).

## Secrets

- `SSH_HOST`, `SSH_USER`, `SSH_KEY`: access to the production server
- `DEST_PATH`: the theme directory on that server

## Artifacts

Test results, coverage reports and the nightly's summary are attached to each run
and kept for 30 days.
