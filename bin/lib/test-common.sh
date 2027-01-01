#!/bin/bash

# Tests for bin/lib/common.sh. Run with: npm run test:shell
#
# Each case runs in its own bash process, because the library is configured by
# the variables and commands that the sourcing script sees. mysqladmin and docker
# are replaced by stubs on PATH, so no database or container is needed.

set -u

LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$(dirname "$LIB_DIR")"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

PASSED=0
FAILED=0

# Source the library under `set -e`, as every bin/ script does, then run $1.
# Leaves STDOUT, STDERR and STATUS behind. Extra arguments are VAR=value pairs.
run() {
    local code="$1"
    shift
    env -u VERBOSE -u QUIET -u TEST_DB_NAME -u TEST_DB_USER -u TEST_DB_PASSWORD -u TEST_DB_HOST \
        PATH="$WORK_DIR/stubs:$PATH" CALLS="$WORK_DIR/calls" "$@" \
        bash -c "set -e; source '$LIB_DIR/common.sh'; $code" \
        >"$WORK_DIR/stdout" 2>"$WORK_DIR/stderr"
    STATUS=$?
    STDOUT="$(cat "$WORK_DIR/stdout")"
    STDERR="$(cat "$WORK_DIR/stderr")"
}

# Install a fake command. It records its arguments, then runs the given body.
stub() {
    mkdir -p "$WORK_DIR/stubs"
    printf '#!/bin/bash\necho "%s $*" >>"$CALLS"\n%s\n' "$1" "$2" >"$WORK_DIR/stubs/$1"
    chmod +x "$WORK_DIR/stubs/$1"
}

reset_stubs() {
    rm -rf "$WORK_DIR/stubs" "$WORK_DIR/calls" "$WORK_DIR/attempts"
    : >"$WORK_DIR/calls"
}

check() {
    local name="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        PASSED=$((PASSED + 1))
        echo "ok   - $name"
    else
        FAILED=$((FAILED + 1))
        echo "FAIL - $name"
        echo "       expected: $expected"
        echo "       actual:   $actual"
    fi
}

check_contains() {
    case "$3" in
        *"$2"*) check "$1" "$2" "$2" ;;
        *) check "$1" "(text containing) $2" "$3" ;;
    esac
}

BLUE=$'\033[0;34m'
NC=$'\033[0m'

# --- Loggers ---------------------------------------------------------------

run 'log_info hello'
check 'log_info writes a blue line to stdout' "${BLUE}ℹ️  hello${NC}" "$STDOUT"

run 'log_error broken'
check 'log_error keeps stdout clean' '' "$STDOUT"
check_contains 'log_error writes to stderr' '❌ broken' "$STDERR"

run 'log_verbose detail; echo after'
check 'log_verbose is silent by default and survives set -e' 'after' "$STDOUT"

run 'log_verbose detail' VERBOSE=true
check_contains 'log_verbose prints when VERBOSE=true' '🔍 detail' "$STDOUT"

run 'QUIET=true; VERBOSE=true; log_info a; log_success b; log_warning c; log_verbose d; log_step e; echo after'
check 'QUIET silences everything but errors' 'after' "$STDOUT"

run 'QUIET=true; log_error broken'
check_contains 'QUIET does not silence errors' '❌ broken' "$STDERR"

run 'log_info hello' QUIET=true
check_contains 'QUIET is not picked up from the environment' 'hello' "$STDOUT"

# --- Test database settings ------------------------------------------------

run 'echo "$TEST_DB_NAME $TEST_DB_USER $TEST_DB_PASSWORD $TEST_DB_HOST"'
check 'TEST_DB_* have defaults' 'wordpress_tests root password db' "$STDOUT"

run 'echo "$TEST_DB_NAME $TEST_DB_HOST"' TEST_DB_NAME=other TEST_DB_HOST=elsewhere
check 'TEST_DB_* can be overridden' 'other elsewhere' "$STDOUT"

# --- wait_for_db -----------------------------------------------------------

reset_stubs
stub mysqladmin 'exit 0'
run 'wait_for_db' TEST_DB_USER=someone TEST_DB_PASSWORD=secret
check 'wait_for_db succeeds once the database answers' 0 "$STATUS"
check 'wait_for_db pings TEST_DB_HOST directly' \
    'mysqladmin ping -hdb -usomeone -psecret --ssl=0 --silent' "$(cat "$WORK_DIR/calls")"

reset_stubs
stub docker 'exit 0'
run 'wait_for_db compose'
check 'wait_for_db compose succeeds once the database answers' 0 "$STATUS"
check 'wait_for_db compose pings from inside the db container' \
    'docker compose exec -T db mysqladmin ping -hlocalhost -uroot -ppassword --silent' "$(cat "$WORK_DIR/calls")"

reset_stubs
stub mysqladmin 'echo x >>"$CALLS.n"; [ "$(wc -l <"$CALLS.n")" -ge 2 ]'
rm -f "$WORK_DIR/calls.n"
run 'wait_for_db'
check 'wait_for_db retries until the database answers' '0 2' "$STATUS $(wc -l <"$WORK_DIR/calls" | tr -d ' ')"

reset_stubs
stub mysqladmin 'echo "no route to db" >&2; exit 1'
run 'wait_for_db; echo unreachable' DB_WAIT_TIMEOUT=1
check 'wait_for_db gives up after DB_WAIT_TIMEOUT and stops the script' 1 "$STATUS"
check_contains 'wait_for_db reports the last error when it gives up' 'no route to db' "$STDERR"

reset_stubs
run 'wait_for_db sideways'
check 'wait_for_db rejects an unknown mode' 1 "$STATUS"

# --- Coverage helpers ------------------------------------------------------

clover() {
    printf '<?xml version="1.0"?><coverage><project><metrics statements="%s" coveredstatements="%s"/></project></coverage>' \
        "$1" "$2" >"$WORK_DIR/clover.xml"
}

run 'require_xmlstarlet'
check 'xmlstarlet is installed (the coverage cases need it)' 0 "$STATUS"

clover 200 150
run "clover_percentage '$WORK_DIR/clover.xml'"
check 'clover_percentage derives the percentage from the totals' '75.00' "$STDOUT"

clover 200 1
run "clover_percentage '$WORK_DIR/clover.xml'"
check 'clover_percentage keeps the leading zero' '0.50' "$STDOUT"

clover 0 0
run "clover_percentage '$WORK_DIR/clover.xml'"
check 'clover_percentage is 0 when there is nothing to cover' '0' "$STDOUT"

run "clover_percentage '$WORK_DIR/missing.xml'"
check 'clover_percentage is 0 when the file is missing' '0' "$STDOUT"

run 'PATH=/nonexistent; require_xmlstarlet; echo unreachable'
check 'require_xmlstarlet stops the script when it is missing' '1 ' "$STATUS $STDOUT"
check_contains 'require_xmlstarlet says how to install it' 'brew install xmlstarlet' "$STDERR"

# --- PHPUnit result counts -------------------------------------------------

counts() {
    printf '%s\n' "$1" >"$WORK_DIR/phpunit.log"
    run "echo \"\$(phpunit_count Tests '$WORK_DIR/phpunit.log') \$(phpunit_count Assertions '$WORK_DIR/phpunit.log')\""
}

counts 'Tests: 80, Assertions: 225, Skipped: 1.'
check 'phpunit_count reads the summary of a run that is not clean' '80 225' "$STDOUT"

counts 'OK (112 tests, 285 assertions)'
check 'phpunit_count reads the summary of a clean run' '112 285' "$STDOUT"

counts 'OK (1 test, 1 assertion)'
check 'phpunit_count reads a single-test run' '1 1' "$STDOUT"

counts 'PHP Fatal error'
check 'phpunit_count is 0 when there is no summary' '0 0' "$STDOUT"

printf '%s\n' 'Tests: 80, Assertions: 225, Skipped: 1.' >"$WORK_DIR/phpunit.log"
run "phpunit_count Skipped '$WORK_DIR/phpunit.log'"
check 'phpunit_count reads the skipped count' '1' "$STDOUT"

printf '%s\n' 'OK (112 tests, 285 assertions)' >"$WORK_DIR/phpunit.log"
run "phpunit_count Skipped '$WORK_DIR/phpunit.log'"
check 'phpunit_count is 0 when nothing was skipped' '0' "$STDOUT"

failed_count() {
    printf '%s\n' "$1" >"$WORK_DIR/phpunit.log"
    run "phpunit_failed_count '$WORK_DIR/phpunit.log'"
}

failed_count 'Tests: 126, Assertions: 303, Errors: 1, Failures: 1, Skipped: 1.'
check 'phpunit_failed_count adds errors to failures' '2' "$STDOUT"

failed_count 'Tests: 125, Assertions: 302, Errors: 3.'
check 'phpunit_failed_count counts a run with only errors' '3' "$STDOUT"

failed_count 'Tests: 125, Assertions: 303, Failures: 2.'
check 'phpunit_failed_count counts a run with only failures' '2' "$STDOUT"

failed_count $'\033[37;41mTests: 126\033[0m\033[37;41m, Assertions: 303\033[0m\033[37;41m, Errors: 1\033[0m\033[37;41m, Failures: 12\033[0m'
check 'phpunit_failed_count reads a colored summary' '13' "$STDOUT"

failed_count $'Errors: 7 in some other tool\nTests: 125, Assertions: 303, Failures: 2.'
check 'phpunit_failed_count reads only the summary line' '2' "$STDOUT"

failed_count 'OK (112 tests, 285 assertions)'
check 'phpunit_failed_count is 0 for a clean run' '0 0' "$STATUS $STDOUT"

failed_count 'PHP Fatal error'
check 'phpunit_failed_count is 0 when there is no summary' '0 0' "$STATUS $STDOUT"

# --- No new copies ---------------------------------------------------------

# A local redefinition silently wins over the library's, which is how the copies
# drifted apart before. Scripts do set QUIET, so it is not checked.
HELPERS="$(sed -n 's/^\([a-z_]*\)() {.*/\1/p' "$LIB_DIR/common.sh" | paste -sd '|' -)"
SETTINGS="$(sed -n 's/^ *\([A-Z_]*\)=.*/\1/p' "$LIB_DIR/common.sh" | grep -v '^QUIET$' | paste -sd '|' -)"
find_copies() {
    grep -nE "^[[:space:]]*($HELPERS)[[:space:]]*\(\)|^[[:space:]]*function ($HELPERS)[^a-z_]|^($SETTINGS)=|mysqladmin ping" "$@" 2>/dev/null
}

printf '%s\n' 'log_info() {' 'function log_error {' "CYAN='x'" 'TEST_DB_HOST=db' 'until mysqladmin ping; do' 'log_other() {' \
    >"$WORK_DIR/copies.sh"
check 'the copy check recognizes each kind of copy' 5 "$(find_copies "$WORK_DIR/copies.sh" | wc -l | tr -d ' ')"

COPIES="$(find_copies "$BIN_DIR"/*)"
check 'no bin/ script redefines what the library provides' '' "$COPIES"

echo ""
echo "$PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
