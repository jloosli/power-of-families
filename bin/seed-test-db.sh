#!/bin/bash

# Test Database Seeding Script
# Fills the test database with the sample content of a scenario. What a scenario
# holds is defined in bin/lib/TestDatabaseFixture.php.

set -e

# Default values
SCENARIO="${SCENARIO:-minimal}"
FORCE=false

source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

# Display usage information
show_usage() {
    echo -e "${BLUE}Test Database Seeding Script${NC}"
    echo ""
    echo "Reinstalls WordPress in the test database, then adds sample content. The"
    echo "content lasts until the next PHPUnit run, which reinstalls it again."
    echo ""
    echo -e "${YELLOW}Usage:${NC}"
    echo "  $0 [SCENARIO] [OPTIONS]"
    echo ""
    echo -e "${YELLOW}Scenarios:${NC}"
    echo "  minimal       Basic test data for simple tests (default)"
    echo "  blog          Complete blog with posts, pages, and users"
    echo "  theme         Custom post types"
    echo "  complex       Nested categories, every role, custom post types"
    echo "  performance   Large dataset for performance testing"
    echo "  security      Titles with markup and SQL in them"
    echo "  accessibility Content focused on accessibility testing"
    echo ""
    echo -e "${YELLOW}Options:${NC}"
    echo "  --force       Seed without confirmation"
    echo "  --verbose     Enable verbose output"
    echo "  --help        Show this help message"
    echo ""
    echo -e "${YELLOW}Environment Variables:${NC}"
    echo "  SCENARIO      Test scenario to seed (default: minimal)"
    echo "  VERBOSE       Enable verbose output (default: false)"
    echo ""
    echo -e "${YELLOW}Examples:${NC}"
    echo "  $0 blog                       # Seed the blog scenario"
    echo "  SCENARIO=theme $0 --force     # Choose it by environment variable"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --force)
            FORCE=true
            shift
            ;;
        --verbose)
            VERBOSE=true
            shift
            ;;
        -h|--help)
            show_usage
            exit 0
            ;;
        -*)
            echo -e "${RED}Unknown option: $1${NC}"
            show_usage
            exit 1
            ;;
        *)
            SCENARIO="$1"
            shift
            ;;
    esac
done

if [ "$FORCE" != true ]; then
    read -p "Replace the test database's content with the $SCENARIO scenario? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "Seeding cancelled"
        exit 0
    fi
fi

wait_for_db compose

if docker compose run --rm -T test php /var/www/html/bin/lib/test-database.php seed "$SCENARIO" </dev/null; then
    log_success "Test database seeded"
else
    log_error "Test database seeding failed"
    exit 1
fi
