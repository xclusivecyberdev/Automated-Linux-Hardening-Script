#!/bin/bash

###############################################################################
# Utility Functions
###############################################################################

# Logging functions
log_info() {
    local msg="$1"
    echo -e "${BLUE}[INFO]${NC} $msg" | tee -a "${LOG_FILE}"
}

log_success() {
    local msg="$1"
    echo -e "${GREEN}[SUCCESS]${NC} $msg" | tee -a "${LOG_FILE}"
}

log_warning() {
    local msg="$1"
    echo -e "${YELLOW}[WARNING]${NC} $msg" | tee -a "${LOG_FILE}"
}

log_error() {
    local msg="$1"
    echo -e "${RED}[ERROR]${NC} $msg" | tee -a "${LOG_FILE}"
}

log_header() {
    local msg="$1"
    echo "" | tee -a "${LOG_FILE}"
    echo -e "${BLUE}╔════════════════════════════════════════════════════════════════════╗${NC}" | tee -a "${LOG_FILE}"
    printf "${BLUE}║${NC} %-66s ${BLUE}║${NC}\n" "$msg" | tee -a "${LOG_FILE}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════════════════╝${NC}" | tee -a "${LOG_FILE}"
    echo "" | tee -a "${LOG_FILE}"
}

# Check result recording
record_check() {
    local check_id="$1"
    local title="$2"
    local status="$3"
    local description="$4"
    local remediation="${5:-}"

    # Update results file
    local temp_file=$(mktemp)
    jq --arg id "$check_id" \
       --arg title "$title" \
       --arg status "$status" \
       --arg desc "$description" \
       --arg rem "$remediation" \
       '.checks += [{
           "id": $id,
           "title": $title,
           "status": $status,
           "description": $desc,
           "remediation": $rem,
           "timestamp": now | strftime("%Y-%m-%dT%H:%M:%SZ")
       }]' "${RESULTS_FILE}" > "$temp_file" && mv "$temp_file" "${RESULTS_FILE}"

    # Update summary
    temp_file=$(mktemp)
    case "$status" in
        "PASS")
            jq '.summary.passed += 1 | .summary.total += 1' "${RESULTS_FILE}" > "$temp_file"
            ;;
        "FAIL")
            jq '.summary.failed += 1 | .summary.total += 1' "${RESULTS_FILE}" > "$temp_file"
            ;;
        "WARNING")
            jq '.summary.warnings += 1 | .summary.total += 1' "${RESULTS_FILE}" > "$temp_file"
            ;;
    esac
    mv "$temp_file" "${RESULTS_FILE}"
}

# Command execution with dry-run support
execute_command() {
    local cmd="$1"
    local description="${2:-Executing command}"

    if [[ "${DRY_RUN:-false}" == "true" ]]; then
        log_info "[DRY RUN] Would execute: $cmd"
        return 0
    else
        log_info "$description"
        eval "$cmd" >> "${LOG_FILE}" 2>&1
        return $?
    fi
}

# Backup file before modification
backup_file() {
    local file="$1"
    if [[ -f "$file" ]]; then
        local backup="${file}.backup.$(date +%Y%m%d-%H%M%S)"
        cp -p "$file" "$backup"
        log_info "Backed up $file to $backup"
    fi
}

# Check if package is installed
is_package_installed() {
    local package="$1"
    if command -v dpkg &> /dev/null; then
        dpkg -l "$package" 2>/dev/null | grep -q "^ii"
    elif command -v rpm &> /dev/null; then
        rpm -q "$package" &> /dev/null
    else
        return 1
    fi
}

# Install package if not present
ensure_package() {
    local package="$1"
    if ! is_package_installed "$package"; then
        log_info "Installing package: $package"
        if command -v apt-get &> /dev/null; then
            execute_command "apt-get install -y $package" "Installing $package"
        elif command -v yum &> /dev/null; then
            execute_command "yum install -y $package" "Installing $package"
        elif command -v dnf &> /dev/null; then
            execute_command "dnf install -y $package" "Installing $package"
        else
            log_error "Unable to install $package - no package manager found"
            return 1
        fi
    fi
}

# Check if service exists
service_exists() {
    local service="$1"
    systemctl list-unit-files | grep -q "^${service}" 2>/dev/null
}

# Show summary
show_summary() {
    local total=$(jq '.summary.total' "${RESULTS_FILE}")
    local passed=$(jq '.summary.passed' "${RESULTS_FILE}")
    local failed=$(jq '.summary.failed' "${RESULTS_FILE}")
    local warnings=$(jq '.summary.warnings' "${RESULTS_FILE}")

    echo ""
    echo -e "${BLUE}╔════════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC}                         SUMMARY REPORT                            ${BLUE}║${NC}"
    echo -e "${BLUE}╠════════════════════════════════════════════════════════════════════╣${NC}"
    printf "${BLUE}║${NC}  Total Checks:    %-47s ${BLUE}║${NC}\n" "$total"
    printf "${BLUE}║${NC}  ${GREEN}Passed:${NC}         %-47s ${BLUE}║${NC}\n" "$passed"
    printf "${BLUE}║${NC}  ${RED}Failed:${NC}         %-47s ${BLUE}║${NC}\n" "$failed"
    printf "${BLUE}║${NC}  ${YELLOW}Warnings:${NC}       %-47s ${BLUE}║${NC}\n" "$warnings"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════════════════╝${NC}"
    echo ""

    # Calculate compliance percentage
    if [[ $total -gt 0 ]]; then
        local compliance=$((passed * 100 / total))
        echo -e "Compliance Score: ${GREEN}${compliance}%${NC}"
    fi
}

# Get distribution info
get_distro() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        echo "$ID"
    else
        echo "unknown"
    fi
}

# Check if running in container
is_container() {
    [[ -f /.dockerenv ]] || [[ -f /run/.containerenv ]] || grep -q docker /proc/1/cgroup 2>/dev/null
}
