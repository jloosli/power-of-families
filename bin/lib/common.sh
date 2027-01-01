# shellcheck shell=bash
#
# Shared helpers for the scripts in bin/. Source it, don't run it:
#
#     source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
#
# Host-side only. install-wp-tests.sh and docker/ci-test.sh are copied into the
# test image on their own, so they cannot source this file.
#
# macOS ships bash 3.2, so keep to what that supports. Tests: npm run test:shell

# Colors for output. Not every script uses every color.
# shellcheck disable=SC2034
{
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    BLUE='\033[0;34m'
    PURPLE='\033[0;35m'
    CYAN='\033[0;36m'
    WHITE='\033[1;37m'
    NC='\033[0m' # No Color
}

# Test database connection. The defaults match docker-compose.yml.
TEST_DB_NAME="${TEST_DB_NAME:-wordpress_tests}"
TEST_DB_USER="${TEST_DB_USER:-root}"
TEST_DB_PASSWORD="${TEST_DB_PASSWORD:-password}"
TEST_DB_HOST="${TEST_DB_HOST:-db}"

# Loggers. VERBOSE=true turns on log_verbose. A script sets QUIET=true after
# sourcing to silence everything but errors; it is reset here so that an
# unrelated QUIET in the environment has no effect.
QUIET=false

log_line() {
    if [ "$QUIET" != true ]; then
        echo -e "$1$2${NC}"
    fi
}

log_info() {
    log_line "$BLUE" "ℹ️  $1"
}

log_success() {
    log_line "$GREEN" "✅ $1"
}

log_warning() {
    log_line "$YELLOW" "⚠️  $1"
}

log_error() {
    echo -e "${RED}❌ $1${NC}" >&2
}

log_verbose() {
    if [ "${VERBOSE:-false}" = true ]; then
        log_line "$PURPLE" "🔍 $1"
    fi
}

log_step() {
    log_line "$CYAN" "🔄 $1"
}

log_debug() {
    log_line "$PURPLE" "🐛 $1"
}

log_profile() {
    log_line "$CYAN" "📊 $1"
}

log_coverage() {
    log_line "$YELLOW" "📈 $1"
}

# Ask the database once whether it is up.
#   ping_db          connect to TEST_DB_HOST with the local MySQL client
#   ping_db compose  ask from inside the db container; needs no local client
ping_db() {
    case "${1:-direct}" in
        direct)
            mysqladmin ping -h"$TEST_DB_HOST" -u"$TEST_DB_USER" -p"$TEST_DB_PASSWORD" --ssl=0 --silent
            ;;
        compose)
            docker compose exec -T db mysqladmin ping -hlocalhost -u"$TEST_DB_USER" -p"$TEST_DB_PASSWORD" --silent
            ;;
        *)
            echo "unknown ping_db mode: $1" >&2
            return 1
            ;;
    esac
}

# Wait until ping_db succeeds; takes the same mode argument. Fails after
# DB_WAIT_TIMEOUT seconds (default 60) with the last error, since a missing
# client or an unresolvable host would otherwise loop forever. The limit applies
# between attempts: it does not interrupt a ping that hangs.
wait_for_db() {
    local timeout="${DB_WAIT_TIMEOUT:-60}"
    local start=$SECONDS
    local last_error

    case "${1:-direct}" in
        direct | compose) ;;
        *)
            log_error "wait_for_db: unknown mode: $1"
            return 1
            ;;
    esac

    log_info "Waiting for database to be ready..."
    until last_error="$(ping_db "$@" 2>&1)"; do
        if [ $((SECONDS - start)) -ge "$timeout" ]; then
            log_error "Database not ready after ${timeout}s: $last_error"
            return 1
        fi
        log_verbose "   Waiting for database..."
        sleep 2
    done
    log_success "Database connection established"
}

# Abort rather than report zeros derived from a missing tool. Without
# xmlstarlet the coverage extractions silently yield empty strings, and a
# healthy suite reports 0% coverage.
require_xmlstarlet() {
    if ! command -v xmlstarlet >/dev/null 2>&1; then
        log_error "xmlstarlet is required to read coverage data but was not found."
        echo -e "${YELLOW}   Install it with: brew install xmlstarlet  (macOS)${NC}" >&2
        echo -e "${YELLOW}                    sudo apt-get install -y xmlstarlet  (Debian/Ubuntu)${NC}" >&2
        exit 1
    fi
}

# Compute overall line-coverage percentage from a Clover XML file.
# PHPUnit's Clover format stores totals on //project/metrics and has NO
# @percentage attribute on the root <coverage> element, so we derive it.
clover_percentage() {
    local file="$1"
    local statements covered
    statements=$(xmlstarlet sel -t -v "//project/metrics/@statements" "$file" 2>/dev/null || echo "0")
    covered=$(xmlstarlet sel -t -v "//project/metrics/@coveredstatements" "$file" 2>/dev/null || echo "0")
    statements=${statements:-0}
    covered=${covered:-0}
    if [ "$statements" -gt 0 ] 2>/dev/null; then
        # printf guarantees a leading zero (bc emits ".50", not "0.50"),
        # keeping the value valid for JSON output and numeric comparisons.
        printf '%.2f' "$(echo "scale=4; $covered * 100 / $statements" | bc -l)"
    else
        echo "0"
    fi
}

# Read a PHPUnit result count ("Tests", "Assertions" or "Skipped") out of a
# captured run log; 0 when absent. PHPUnit prints its summary in two shapes:
#
#   Tests: 80, Assertions: 225, Skipped: 1.   <- any run that is not clean
#   OK (112 tests, 285 assertions)            <- a fully clean run
phpunit_count() {
    local label="$1" file="$2"
    local count ok_line word

    count=$(grep -o "$label: [0-9]*" "$file" | grep -o "[0-9]*" | tail -1)

    if [ -z "$count" ]; then
        # A single-test run says "OK (1 test, 1 assertion)", hence the
        # optional trailing s on both nouns.
        word=$(printf '%s' "$label" | tr '[:upper:]' '[:lower:]')
        word="${word%s}"
        ok_line=$(grep -oE "OK \([0-9]+ tests?, [0-9]+ assertions?\)" "$file" | tail -1)
        count=$(printf '%s' "$ok_line" | grep -oE "[0-9]+ $word" | grep -oE "[0-9]+" || true)
    fi

    echo "${count:-0}"
}

# Count the broken tests in a captured PHPUnit run log. A test that throws is
# an error, not a failure, so both count. PHPUnit omits either field when it is
# zero, and prints neither for a clean run. Only the summary line is read: the
# log also holds the output of everything that ran before PHPUnit.
phpunit_failed_count() {
    grep -E "Tests: [0-9]+.*Assertions: [0-9]+" "$1" | tail -1 \
        | grep -oE "(Errors|Failures): [0-9]+" | awk '{ sum += $2 } END { print sum + 0 }'
}
