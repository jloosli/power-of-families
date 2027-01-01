#!/bin/bash

# Test Database Isolation Verification Script
# Comprehensive verification of test database isolation

set -e

# Default values
DEV_DB_NAME="${DEV_DB_NAME:-poweroffamilies}"
VERBOSE="${VERBOSE:-false}"
OUTPUT_FORMAT="${OUTPUT_FORMAT:-text}"

source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

# Display usage information
show_usage() {
    echo -e "${BLUE}Test Database Isolation Verification Script${NC}"
    echo ""
    echo -e "${YELLOW}Usage:${NC}"
    echo "  $0 [OPTIONS]"
    echo ""
    echo -e "${YELLOW}Options:${NC}"
    echo "  --verbose       Enable verbose output"
    echo "  --json          Output results in JSON format"
    echo "  --xml           Output results in XML format"
    echo "  --html          Output results in HTML format"
    echo "  --report        Generate detailed report file"
    echo "  --help          Show this help message"
    echo ""
    echo -e "${YELLOW}Environment Variables:${NC}"
    echo "  TEST_DB_NAME    Test database name (default: wordpress_tests)"
    echo "  DEV_DB_NAME     Development database name (default: poweroffamilies)"
    echo "  TEST_DB_USER    Test database user (default: root)"
    echo "  TEST_DB_PASSWORD Test database password (default: password)"
    echo "  VERBOSE         Enable verbose output (default: false)"
    echo "  OUTPUT_FORMAT   Output format: text, json, xml, html (default: text)"
    echo ""
    echo -e "${YELLOW}Examples:${NC}"
    echo "  $0                              # Basic verification"
    echo "  $0 --verbose --json            # Verbose JSON output"
    echo "  $0 --html --report             # HTML report with file output"
    echo "  VERBOSE=true $0 --xml          # Verbose XML using environment variable"
}

# Parse command line arguments
JSON_OUTPUT=false
XML_OUTPUT=false
HTML_OUTPUT=false
GENERATE_REPORT=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --verbose)
            VERBOSE=true
            shift
            ;;
        --json)
            JSON_OUTPUT=true
            OUTPUT_FORMAT="json"
            shift
            ;;
        --xml)
            XML_OUTPUT=true
            OUTPUT_FORMAT="xml"
            shift
            ;;
        --html)
            HTML_OUTPUT=true
            OUTPUT_FORMAT="html"
            shift
            ;;
        --report)
            GENERATE_REPORT=true
            shift
            ;;
        -h|--help)
            show_usage
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            show_usage
            exit 1
            ;;
    esac
done

# Keep progress messages out of machine-readable output unless asked for
if [ "$OUTPUT_FORMAT" != "text" ] && [ "$VERBOSE" != true ]; then
    QUIET=true
fi

# Run the verifier inside the test container. TEST_DB_HOST is left to
# docker-compose.yml: an address that works on the host may not work in there.
run_verifier() {
    docker compose run --rm -T \
        -e TEST_DB_NAME="$TEST_DB_NAME" \
        -e TEST_DB_USER="$TEST_DB_USER" \
        -e TEST_DB_PASSWORD="$TEST_DB_PASSWORD" \
        -e DEV_DB_NAME="$DEV_DB_NAME" \
        -e OUTPUT_FORMAT="$OUTPUT_FORMAT" \
        test php /var/www/html/bin/lib/test-database.php verify-isolation </dev/null
}

# Run verification
run_verification() {
    log_info "Running database isolation verification..."
    
    # Run the verification script
    if run_verifier; then
        log_success "Verification completed successfully"
        return 0
    else
        log_error "Verification failed"
        return 1
    fi
}

# Generate report file
generate_report() {
    if [ "$GENERATE_REPORT" = true ]; then
        local timestamp=$(date +"%Y%m%d_%H%M%S")
        local report_file="test-isolation-report-${timestamp}.${OUTPUT_FORMAT}"
        
        log_info "Generating report file: $report_file"
        
        # Run verification and save to file
        run_verifier > "$report_file"
        
        if [ $? -eq 0 ]; then
            log_success "Report generated: $report_file"
        else
            log_error "Failed to generate report"
            return 1
        fi
    fi
}

# Main execution
main() {
    if [ "$QUIET" != true ]; then
        echo -e "${BLUE}🔍 Test Database Isolation Verification${NC}"
        echo ""
    fi
    
    # Wait for database
    wait_for_db compose
    
    # Run verification
    if run_verification; then
        # Generate report if requested
        generate_report
        
        log_success "Database isolation verification completed!"
        
        if [ "$OUTPUT_FORMAT" = "text" ]; then
            echo ""
            echo -e "${BLUE}💡 Next steps:${NC}"
            echo -e "  Run tests: ${GREEN}npm run test:php${NC}"
            echo -e "  Clean up: ${GREEN}bash bin/cleanup-test-db.sh${NC}"
            echo -e "  Reset: ${GREEN}bash bin/reset-test-db.sh${NC}"
        fi
    else
        log_error "Database isolation verification failed!"
        exit 1
    fi
}

# Run main function
main
