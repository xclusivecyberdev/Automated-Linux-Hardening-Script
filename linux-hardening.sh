#!/bin/bash

###############################################################################
# Linux System Hardening Automation Script
# Applies CIS benchmarks, configures firewall, audits system, and generates
# compliance reports
###############################################################################

set -euo pipefail

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/lib"
CONFIG_DIR="${SCRIPT_DIR}/config"
TEMPLATE_DIR="${SCRIPT_DIR}/templates"
REPORT_DIR="${SCRIPT_DIR}/reports"
LOG_DIR="${SCRIPT_DIR}/logs"

# Create necessary directories
mkdir -p "${REPORT_DIR}" "${LOG_DIR}"

# Log file
LOG_FILE="${LOG_DIR}/hardening-$(date +%Y%m%d-%H%M%S).log"
RESULTS_FILE="${LOG_DIR}/results-$(date +%Y%m%d-%H%M%S).json"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Source library files
source "${LIB_DIR}/utils.sh"
source "${LIB_DIR}/cis_benchmarks.sh"
source "${LIB_DIR}/services.sh"
source "${LIB_DIR}/firewall.sh"
source "${LIB_DIR}/audit.sh"
source "${LIB_DIR}/report.sh"

# Load configuration
if [[ -f "${CONFIG_DIR}/hardening.conf" ]]; then
    source "${CONFIG_DIR}/hardening.conf"
fi

###############################################################################
# Functions
###############################################################################

show_banner() {
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════════╗
║                                                                   ║
║     Linux System Hardening Automation Script                     ║
║     CIS Benchmark Compliance & Security Auditing Tool            ║
║                                                                   ║
╚═══════════════════════════════════════════════════════════════════╝
EOF
    echo ""
}

show_usage() {
    cat << EOF
Usage: $0 [OPTIONS]

OPTIONS:
    -a, --audit-only        Run audit only without making changes
    -h, --harden            Apply hardening configurations
    -f, --firewall          Configure firewall rules
    -s, --services          Disable insecure services
    -c, --cis               Apply CIS benchmarks
    -r, --report FORMAT     Generate report (html|json|text)
    -A, --all              Run all hardening steps (default)
    --dry-run              Show what would be done without making changes
    --help                 Show this help message

EXAMPLES:
    $0 --audit-only --report html          # Audit and generate HTML report
    $0 --harden --all                      # Apply all hardening
    $0 --dry-run --all                     # Preview all changes
    $0 -c -f -s -r json                    # Apply CIS, firewall, services, JSON report

EOF
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "This script must be run as root"
        exit 1
    fi
}

initialize_results() {
    cat > "${RESULTS_FILE}" << EOF
{
  "scan_date": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "hostname": "$(hostname)",
  "os": "$(cat /etc/os-release 2>/dev/null | grep PRETTY_NAME | cut -d= -f2 | tr -d '"' || echo 'Unknown')",
  "kernel": "$(uname -r)",
  "checks": [],
  "summary": {
    "total": 0,
    "passed": 0,
    "failed": 0,
    "warnings": 0
  }
}
EOF
}

main() {
    local audit_only=false
    local apply_hardening=false
    local configure_firewall=false
    local disable_services=false
    local apply_cis=false
    local report_format=""
    local dry_run=false
    local run_all=false

    # Parse arguments
    if [[ $# -eq 0 ]]; then
        run_all=true
        apply_hardening=true
    fi

    while [[ $# -gt 0 ]]; do
        case $1 in
            -a|--audit-only)
                audit_only=true
                shift
                ;;
            -h|--harden)
                apply_hardening=true
                shift
                ;;
            -f|--firewall)
                configure_firewall=true
                shift
                ;;
            -s|--services)
                disable_services=true
                shift
                ;;
            -c|--cis)
                apply_cis=true
                shift
                ;;
            -r|--report)
                report_format="$2"
                shift 2
                ;;
            -A|--all)
                run_all=true
                apply_hardening=true
                shift
                ;;
            --dry-run)
                dry_run=true
                export DRY_RUN=true
                shift
                ;;
            --help)
                show_usage
                exit 0
                ;;
            *)
                echo "Unknown option: $1"
                show_usage
                exit 1
                ;;
        esac
    done

    # Enable all if --all is specified
    if [[ "$run_all" == true ]]; then
        configure_firewall=true
        disable_services=true
        apply_cis=true
        report_format="html"
    fi

    # Start
    show_banner
    check_root

    log_info "Starting Linux System Hardening"
    log_info "Log file: ${LOG_FILE}"

    if [[ "$dry_run" == true ]]; then
        log_warning "DRY RUN MODE - No changes will be made"
    fi

    initialize_results

    # Run audit
    log_header "SYSTEM AUDIT"
    run_system_audit

    # Apply hardening if requested
    if [[ "$apply_hardening" == true ]] && [[ "$audit_only" == false ]]; then

        if [[ "$apply_cis" == true ]]; then
            log_header "APPLYING CIS BENCHMARKS"
            apply_cis_benchmarks
        fi

        if [[ "$disable_services" == true ]]; then
            log_header "MANAGING INSECURE SERVICES"
            manage_insecure_services
        fi

        if [[ "$configure_firewall" == true ]]; then
            log_header "CONFIGURING FIREWALL"
            configure_system_firewall
        fi
    fi

    # Generate report
    if [[ -n "$report_format" ]]; then
        log_header "GENERATING COMPLIANCE REPORT"
        generate_report "$report_format"
    fi

    # Summary
    log_header "HARDENING COMPLETE"
    show_summary

    log_info "Results saved to: ${RESULTS_FILE}"
    if [[ -n "$report_format" ]]; then
        log_info "Report saved to: ${REPORT_DIR}"
    fi
}

# Run main function
main "$@"
