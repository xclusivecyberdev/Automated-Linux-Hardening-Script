#!/bin/bash

###############################################################################
# System Audit Module
# Performs comprehensive security audit of the system
###############################################################################

run_system_audit() {
    log_info "Running system security audit..."

    # System information
    audit_system_info

    # User and authentication audit
    audit_users_and_auth

    # File system audit
    audit_filesystem

    # Network audit
    audit_network

    # Process audit
    audit_processes

    # Package audit
    audit_packages

    # Security tools audit
    audit_security_tools

    log_success "System audit completed"
}

###############################################################################
# System Information Audit
###############################################################################

audit_system_info() {
    log_info "Auditing system information..."

    local hostname=$(hostname)
    local kernel=$(uname -r)
    local os=$(cat /etc/os-release 2>/dev/null | grep PRETTY_NAME | cut -d= -f2 | tr -d '"' || echo 'Unknown')
    local uptime=$(uptime -p 2>/dev/null || uptime)

    log_info "Hostname: $hostname"
    log_info "OS: $os"
    log_info "Kernel: $kernel"
    log_info "Uptime: $uptime"

    # Check kernel version for known vulnerabilities
    check_id="AUDIT-001"
    record_check "$check_id" "System information collected" "PASS" "Basic system information gathered" ""

    # Check if system needs reboot
    if [[ -f /var/run/reboot-required ]]; then
        record_check "AUDIT-002" "Reboot required" "WARNING" "System reboot required for updates" ""
        log_warning "System reboot is required"
    else
        record_check "AUDIT-002" "Reboot status" "PASS" "No reboot required" ""
    fi
}

###############################################################################
# User and Authentication Audit
###############################################################################

audit_users_and_auth() {
    log_info "Auditing users and authentication..."

    # Check for users with UID 0 (root privileges)
    check_id="AUDIT-101"
    local root_users=$(awk -F: '($3 == 0) {print $1}' /etc/passwd)
    local root_count=$(echo "$root_users" | wc -l)

    if [[ $root_count -gt 1 ]]; then
        record_check "$check_id" "Multiple root users" "FAIL" "Found $root_count users with UID 0: $root_users" "Only root should have UID 0"
        log_error "Multiple users with UID 0 found: $root_users"
    else
        record_check "$check_id" "Root user check" "PASS" "Only root has UID 0" ""
    fi

    # Check for users with empty passwords
    check_id="AUDIT-102"
    local empty_pass=$(awk -F: '($2 == "") {print $1}' /etc/shadow 2>/dev/null)

    if [[ -n "$empty_pass" ]]; then
        record_check "$check_id" "Empty passwords" "FAIL" "Users with empty passwords: $empty_pass" "Set passwords for all users"
        log_error "Users with empty passwords found: $empty_pass"
    else
        record_check "$check_id" "Empty passwords" "PASS" "No users with empty passwords" ""
    fi

    # Check for users with no password set (locked accounts are OK)
    check_id="AUDIT-103"
    local no_login=$(awk -F: '($2 == "!" || $2 == "*") {print $1}' /etc/shadow 2>/dev/null | wc -l)
    log_info "System accounts with disabled login: $no_login"
    record_check "$check_id" "Locked accounts" "PASS" "$no_login accounts properly locked" ""

    # Check password aging for interactive users
    check_id="AUDIT-104"
    log_info "Checking password aging policies..."

    while IFS=: read -r username uid; do
        if [[ $uid -ge 1000 ]] && [[ $uid -lt 65534 ]]; then
            local pass_max=$(chage -l "$username" 2>/dev/null | grep "Maximum number of days" | awk '{print $NF}')

            if [[ "$pass_max" == "99999" ]] || [[ "$pass_max" -gt 90 ]]; then
                log_warning "User $username has password max age of $pass_max days"
                record_check "AUDIT-104-$username" "Password aging for $username" "WARNING" "Password max age is $pass_max (should be <= 90)" ""
            fi
        fi
    done < <(awk -F: '{print $1":"$3}' /etc/passwd)

    # Check for duplicate UIDs
    check_id="AUDIT-105"
    local dup_uids=$(awk -F: '{print $3}' /etc/passwd | sort | uniq -d)

    if [[ -n "$dup_uids" ]]; then
        record_check "$check_id" "Duplicate UIDs" "FAIL" "Duplicate UIDs found: $dup_uids" "Ensure all UIDs are unique"
        log_error "Duplicate UIDs found: $dup_uids"
    else
        record_check "$check_id" "Duplicate UIDs" "PASS" "All UIDs are unique" ""
    fi

    # Check for duplicate GIDs
    check_id="AUDIT-106"
    local dup_gids=$(awk -F: '{print $3}' /etc/group | sort | uniq -d)

    if [[ -n "$dup_gids" ]]; then
        record_check "$check_id" "Duplicate GIDs" "FAIL" "Duplicate GIDs found: $dup_gids" "Ensure all GIDs are unique"
        log_error "Duplicate GIDs found: $dup_gids"
    else
        record_check "$check_id" "Duplicate GIDs" "PASS" "All GIDs are unique" ""
    fi

    # Check SSH configuration
    audit_ssh_config

    # Check sudo configuration
    audit_sudo_config
}

audit_ssh_config() {
    log_info "Auditing SSH configuration..."

    if [[ ! -f /etc/ssh/sshd_config ]]; then
        record_check "AUDIT-201" "SSH configuration" "WARNING" "SSH not installed or configured" ""
        return
    fi

    local sshd_config="/etc/ssh/sshd_config"

    # Check PermitRootLogin
    check_id="AUDIT-201"
    if grep -q "^PermitRootLogin yes" "$sshd_config"; then
        record_check "$check_id" "SSH root login" "FAIL" "Root login via SSH is permitted" "Set PermitRootLogin no"
        log_error "SSH permits root login"
    elif grep -q "^PermitRootLogin no" "$sshd_config"; then
        record_check "$check_id" "SSH root login" "PASS" "Root login via SSH is disabled" ""
    else
        record_check "$check_id" "SSH root login" "WARNING" "PermitRootLogin not explicitly set" ""
    fi

    # Check PasswordAuthentication
    check_id="AUDIT-202"
    if grep -q "^PasswordAuthentication yes" "$sshd_config"; then
        record_check "$check_id" "SSH password auth" "WARNING" "Password authentication enabled (consider key-based)" ""
    else
        record_check "$check_id" "SSH password auth" "PASS" "Password authentication configured" ""
    fi

    # Check PermitEmptyPasswords
    check_id="AUDIT-203"
    if grep -q "^PermitEmptyPasswords yes" "$sshd_config"; then
        record_check "$check_id" "SSH empty passwords" "FAIL" "Empty passwords permitted" "Set PermitEmptyPasswords no"
        log_error "SSH permits empty passwords"
    else
        record_check "$check_id" "SSH empty passwords" "PASS" "Empty passwords not permitted" ""
    fi

    # Check Protocol
    check_id="AUDIT-204"
    if grep -q "^Protocol 1" "$sshd_config"; then
        record_check "$check_id" "SSH protocol" "FAIL" "SSH Protocol 1 enabled (insecure)" "Use Protocol 2 only"
        log_error "SSH Protocol 1 is enabled (insecure)"
    else
        record_check "$check_id" "SSH protocol" "PASS" "SSH protocol configured correctly" ""
    fi

    # Check X11Forwarding
    check_id="AUDIT-205"
    if grep -q "^X11Forwarding yes" "$sshd_config"; then
        record_check "$check_id" "SSH X11 forwarding" "WARNING" "X11 forwarding enabled" "Consider disabling if not needed"
    else
        record_check "$check_id" "SSH X11 forwarding" "PASS" "X11 forwarding disabled or not set" ""
    fi

    # Check MaxAuthTries
    check_id="AUDIT-206"
    local max_auth=$(grep "^MaxAuthTries" "$sshd_config" | awk '{print $2}')
    if [[ -n "$max_auth" ]] && [[ $max_auth -le 4 ]]; then
        record_check "$check_id" "SSH max auth tries" "PASS" "MaxAuthTries set to $max_auth" ""
    else
        record_check "$check_id" "SSH max auth tries" "WARNING" "MaxAuthTries not set or too high" "Set MaxAuthTries 4"
    fi
}

audit_sudo_config() {
    log_info "Auditing sudo configuration..."

    # Check if sudo is installed
    if ! command -v sudo &> /dev/null; then
        record_check "AUDIT-301" "sudo installation" "WARNING" "sudo not installed" ""
        return
    fi

    # Check for NOPASSWD entries
    check_id="AUDIT-301"
    local nopasswd=$(grep -r "NOPASSWD" /etc/sudoers /etc/sudoers.d/ 2>/dev/null | grep -v "^#")

    if [[ -n "$nopasswd" ]]; then
        record_check "$check_id" "sudo NOPASSWD" "WARNING" "NOPASSWD entries found in sudoers" "Review sudo NOPASSWD configurations"
        log_warning "NOPASSWD entries found in sudoers configuration"
    else
        record_check "$check_id" "sudo NOPASSWD" "PASS" "No NOPASSWD entries found" ""
    fi

    # Check sudoers file permissions
    check_id="AUDIT-302"
    if [[ -f /etc/sudoers ]]; then
        local perms=$(stat -c "%a" /etc/sudoers)
        if [[ "$perms" == "440" ]] || [[ "$perms" == "400" ]]; then
            record_check "$check_id" "sudoers permissions" "PASS" "sudoers file has correct permissions" ""
        else
            record_check "$check_id" "sudoers permissions" "FAIL" "sudoers file has permissions $perms" "Set permissions to 440"
            log_error "sudoers file has incorrect permissions: $perms"
        fi
    fi
}

###############################################################################
# Filesystem Audit
###############################################################################

audit_filesystem() {
    log_info "Auditing filesystem..."

    # Check for world-writable files
    check_id="AUDIT-401"
    log_info "Scanning for world-writable files (this may take a while)..."

    local world_writable_count=0
    if command -v timeout &> /dev/null; then
        world_writable_count=$(timeout 60 find / -xdev -type f -perm -0002 2>/dev/null | wc -l)
    else
        world_writable_count=$(find / -xdev -type f -perm -0002 2>/dev/null | head -100 | wc -l)
    fi

    if [[ $world_writable_count -gt 0 ]]; then
        record_check "$check_id" "World-writable files" "WARNING" "Found $world_writable_count world-writable files" "Review and fix permissions"
        log_warning "Found $world_writable_count world-writable files"
    else
        record_check "$check_id" "World-writable files" "PASS" "No world-writable files found" ""
    fi

    # Check for unowned files
    check_id="AUDIT-402"
    log_info "Scanning for unowned files..."

    local unowned_count=0
    if command -v timeout &> /dev/null; then
        unowned_count=$(timeout 60 find / -xdev -nouser -o -nogroup 2>/dev/null | wc -l)
    else
        unowned_count=$(find / -xdev -nouser -o -nogroup 2>/dev/null | head -100 | wc -l)
    fi

    if [[ $unowned_count -gt 0 ]]; then
        record_check "$check_id" "Unowned files" "WARNING" "Found $unowned_count unowned files" "Assign proper ownership"
        log_warning "Found $unowned_count unowned files"
    else
        record_check "$check_id" "Unowned files" "PASS" "No unowned files found" ""
    fi

    # Check for SUID/SGID files
    check_id="AUDIT-403"
    log_info "Scanning for SUID/SGID files..."

    local suid_count=0
    if command -v timeout &> /dev/null; then
        suid_count=$(timeout 60 find / -xdev \( -perm -4000 -o -perm -2000 \) -type f 2>/dev/null | wc -l)
    else
        suid_count=$(find / -xdev \( -perm -4000 -o -perm -2000 \) -type f 2>/dev/null | head -100 | wc -l)
    fi

    log_info "Found $suid_count SUID/SGID files"
    record_check "$check_id" "SUID/SGID files" "PASS" "Found $suid_count SUID/SGID files (review manually)" ""

    # Check home directory permissions
    check_id="AUDIT-404"
    log_info "Checking home directory permissions..."

    local bad_home_perms=0
    while IFS=: read -r username uid gid home; do
        if [[ $uid -ge 1000 ]] && [[ $uid -lt 65534 ]] && [[ -d "$home" ]]; then
            local perms=$(stat -c "%a" "$home" 2>/dev/null)
            if [[ ${perms: -1} -gt 5 ]]; then
                log_warning "Home directory $home has excessive permissions: $perms"
                ((bad_home_perms++))
            fi
        fi
    done < /etc/passwd

    if [[ $bad_home_perms -gt 0 ]]; then
        record_check "$check_id" "Home directory permissions" "WARNING" "$bad_home_perms home directories have excessive permissions" "Review and restrict permissions"
    else
        record_check "$check_id" "Home directory permissions" "PASS" "Home directory permissions are appropriate" ""
    fi
}

###############################################################################
# Network Audit
###############################################################################

audit_network() {
    log_info "Auditing network configuration..."

    # Check listening ports
    check_id="AUDIT-501"
    log_info "Scanning listening ports..."

    if command -v ss &> /dev/null; then
        local listening_ports=$(ss -tuln | grep LISTEN | wc -l)
        record_check "$check_id" "Listening ports" "PASS" "Found $listening_ports listening ports" ""

        log_info "Listening services:"
        ss -tulpn | grep LISTEN | tee -a "${LOG_FILE}"
    elif command -v netstat &> /dev/null; then
        local listening_ports=$(netstat -tuln | grep LISTEN | wc -l)
        record_check "$check_id" "Listening ports" "PASS" "Found $listening_ports listening ports" ""

        log_info "Listening services:"
        netstat -tulpn | grep LISTEN | tee -a "${LOG_FILE}"
    fi

    # Check for promiscuous mode interfaces
    check_id="AUDIT-502"
    local promisc=$(ip link | grep PROMISC || echo "")

    if [[ -n "$promisc" ]]; then
        record_check "$check_id" "Promiscuous mode" "WARNING" "Network interfaces in promiscuous mode detected" "Investigate interfaces"
        log_warning "Network interfaces in promiscuous mode detected"
    else
        record_check "$check_id" "Promiscuous mode" "PASS" "No interfaces in promiscuous mode" ""
    fi

    # Check IPv6 status
    check_id="AUDIT-503"
    if [[ -d /proc/sys/net/ipv6 ]]; then
        local ipv6_disabled=$(cat /proc/sys/net/ipv6/conf/all/disable_ipv6 2>/dev/null)
        if [[ "$ipv6_disabled" == "1" ]]; then
            record_check "$check_id" "IPv6 status" "PASS" "IPv6 is disabled" ""
        else
            record_check "$check_id" "IPv6 status" "WARNING" "IPv6 is enabled (ensure it's needed and secured)" ""
        fi
    fi
}

###############################################################################
# Process Audit
###############################################################################

audit_processes() {
    log_info "Auditing running processes..."

    # Check for processes running as root
    check_id="AUDIT-601"
    local root_processes=$(ps aux | grep "^root" | wc -l)
    log_info "Processes running as root: $root_processes"
    record_check "$check_id" "Root processes" "PASS" "$root_processes processes running as root" ""

    # Check for suspicious processes
    check_id="AUDIT-602"
    local suspicious=("nc" "netcat" "ncat" "telnet" "rsh" "rlogin")

    for proc in "${suspicious[@]}"; do
        if pgrep -x "$proc" &> /dev/null; then
            record_check "AUDIT-602-$proc" "Suspicious process: $proc" "WARNING" "Process $proc is running" "Investigate"
            log_warning "Suspicious process running: $proc"
        fi
    done
}

###############################################################################
# Package Audit
###############################################################################

audit_packages() {
    log_info "Auditing installed packages..."

    # Check for available updates
    check_id="AUDIT-701"

    if command -v apt-get &> /dev/null; then
        log_info "Checking for available updates (apt)..."
        apt-get update -qq 2>/dev/null || true
        local updates=$(apt list --upgradable 2>/dev/null | grep -c "upgradable" || echo "0")

        if [[ $updates -gt 0 ]]; then
            record_check "$check_id" "Package updates" "WARNING" "$updates package updates available" "Run system updates"
            log_warning "$updates package updates available"
        else
            record_check "$check_id" "Package updates" "PASS" "System is up to date" ""
        fi
    elif command -v yum &> /dev/null; then
        log_info "Checking for available updates (yum)..."
        local updates=$(yum check-update 2>/dev/null | grep -c "^[a-zA-Z]" || echo "0")

        if [[ $updates -gt 0 ]]; then
            record_check "$check_id" "Package updates" "WARNING" "$updates package updates available" "Run system updates"
            log_warning "$updates package updates available"
        else
            record_check "$check_id" "Package updates" "PASS" "System is up to date" ""
        fi
    fi
}

###############################################################################
# Security Tools Audit
###############################################################################

audit_security_tools() {
    log_info "Auditing security tools..."

    # Check for antivirus
    check_id="AUDIT-801"
    if command -v clamscan &> /dev/null; then
        record_check "$check_id" "Antivirus" "PASS" "ClamAV is installed" ""
    else
        record_check "$check_id" "Antivirus" "WARNING" "No antivirus detected" "Consider installing ClamAV"
    fi

    # Check for intrusion detection
    check_id="AUDIT-802"
    if command -v aide &> /dev/null || command -v tripwire &> /dev/null; then
        record_check "$check_id" "Intrusion detection" "PASS" "AIDE or Tripwire is installed" ""
    else
        record_check "$check_id" "Intrusion detection" "WARNING" "No file integrity monitoring detected" "Consider installing AIDE"
    fi

    # Check for rootkit detection
    check_id="AUDIT-803"
    if command -v rkhunter &> /dev/null || command -v chkrootkit &> /dev/null; then
        record_check "$check_id" "Rootkit detection" "PASS" "rkhunter or chkrootkit is installed" ""
    else
        record_check "$check_id" "Rootkit detection" "WARNING" "No rootkit detection tool installed" "Consider installing rkhunter"
    fi

    # Check for fail2ban
    check_id="AUDIT-804"
    if systemctl is-active fail2ban &> /dev/null; then
        record_check "$check_id" "fail2ban" "PASS" "fail2ban is active" ""
    else
        record_check "$check_id" "fail2ban" "WARNING" "fail2ban not active" "Consider installing fail2ban"
    fi
}
