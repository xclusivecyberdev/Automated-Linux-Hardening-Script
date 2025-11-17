#!/bin/bash

###############################################################################
# CIS Benchmark Implementation
# Implements various CIS benchmark controls for Linux systems
###############################################################################

apply_cis_benchmarks() {
    log_info "Applying CIS Benchmark controls..."

    # Filesystem Configuration
    cis_filesystem_hardening

    # Access Control
    cis_access_control

    # System Settings
    cis_system_settings

    # User Accounts and Environment
    cis_user_accounts

    # Network Configuration
    cis_network_hardening

    # Logging and Auditing
    cis_logging_auditing

    log_success "CIS Benchmark application completed"
}

###############################################################################
# Filesystem Hardening
###############################################################################

cis_filesystem_hardening() {
    log_info "Applying filesystem hardening..."

    # 1.1.1.1 - Ensure mounting of cramfs filesystems is disabled
    check_id="1.1.1.1"
    if ! grep -q "install cramfs /bin/true" /etc/modprobe.d/* 2>/dev/null; then
        record_check "$check_id" "Disable cramfs filesystem" "FAIL" "cramfs filesystem not disabled" "Disabling cramfs"
        execute_command "echo 'install cramfs /bin/true' > /etc/modprobe.d/cramfs.conf" "Disabling cramfs"
        execute_command "rmmod cramfs 2>/dev/null || true" "Removing cramfs module"
    else
        record_check "$check_id" "Disable cramfs filesystem" "PASS" "cramfs filesystem disabled" ""
    fi

    # 1.1.1.2 - Ensure mounting of freevxfs filesystems is disabled
    check_id="1.1.1.2"
    if ! grep -q "install freevxfs /bin/true" /etc/modprobe.d/* 2>/dev/null; then
        record_check "$check_id" "Disable freevxfs filesystem" "FAIL" "freevxfs filesystem not disabled" "Disabling freevxfs"
        execute_command "echo 'install freevxfs /bin/true' > /etc/modprobe.d/freevxfs.conf" "Disabling freevxfs"
        execute_command "rmmod freevxfs 2>/dev/null || true" "Removing freevxfs module"
    else
        record_check "$check_id" "Disable freevxfs filesystem" "PASS" "freevxfs filesystem disabled" ""
    fi

    # 1.1.1.3 - Ensure mounting of jffs2 filesystems is disabled
    check_id="1.1.1.3"
    if ! grep -q "install jffs2 /bin/true" /etc/modprobe.d/* 2>/dev/null; then
        record_check "$check_id" "Disable jffs2 filesystem" "FAIL" "jffs2 filesystem not disabled" "Disabling jffs2"
        execute_command "echo 'install jffs2 /bin/true' > /etc/modprobe.d/jffs2.conf" "Disabling jffs2"
        execute_command "rmmod jffs2 2>/dev/null || true" "Removing jffs2 module"
    else
        record_check "$check_id" "Disable jffs2 filesystem" "PASS" "jffs2 filesystem disabled" ""
    fi

    # 1.1.1.4 - Ensure mounting of hfs filesystems is disabled
    check_id="1.1.1.4"
    if ! grep -q "install hfs /bin/true" /etc/modprobe.d/* 2>/dev/null; then
        record_check "$check_id" "Disable hfs filesystem" "FAIL" "hfs filesystem not disabled" "Disabling hfs"
        execute_command "echo 'install hfs /bin/true' > /etc/modprobe.d/hfs.conf" "Disabling hfs"
        execute_command "rmmod hfs 2>/dev/null || true" "Removing hfs module"
    else
        record_check "$check_id" "Disable hfs filesystem" "PASS" "hfs filesystem disabled" ""
    fi

    # 1.1.1.5 - Ensure mounting of hfsplus filesystems is disabled
    check_id="1.1.1.5"
    if ! grep -q "install hfsplus /bin/true" /etc/modprobe.d/* 2>/dev/null; then
        record_check "$check_id" "Disable hfsplus filesystem" "FAIL" "hfsplus filesystem not disabled" "Disabling hfsplus"
        execute_command "echo 'install hfsplus /bin/true' > /etc/modprobe.d/hfsplus.conf" "Disabling hfsplus"
        execute_command "rmmod hfsplus 2>/dev/null || true" "Removing hfsplus module"
    else
        record_check "$check_id" "Disable hfsplus filesystem" "PASS" "hfsplus filesystem disabled" ""
    fi

    # 1.1.1.6 - Ensure mounting of udf filesystems is disabled
    check_id="1.1.1.6"
    if ! grep -q "install udf /bin/true" /etc/modprobe.d/* 2>/dev/null; then
        record_check "$check_id" "Disable udf filesystem" "FAIL" "udf filesystem not disabled" "Disabling udf"
        execute_command "echo 'install udf /bin/true' > /etc/modprobe.d/udf.conf" "Disabling udf"
        execute_command "rmmod udf 2>/dev/null || true" "Removing udf module"
    else
        record_check "$check_id" "Disable udf filesystem" "PASS" "udf filesystem disabled" ""
    fi

    # 1.1.21 - Ensure sticky bit is set on all world-writable directories
    check_id="1.1.21"
    world_writable_dirs=$(df --local -P | awk '{if (NR!=1) print $6}' | xargs -I '{}' find '{}' -xdev -type d \( -perm -0002 -a ! -perm -1000 \) 2>/dev/null | wc -l)
    if [[ $world_writable_dirs -gt 0 ]]; then
        record_check "$check_id" "Sticky bit on world-writable directories" "FAIL" "$world_writable_dirs directories without sticky bit" "Setting sticky bit"
        execute_command "df --local -P | awk '{if (NR!=1) print \$6}' | xargs -I '{}' find '{}' -xdev -type d -perm -0002 -a ! -perm -1000 -exec chmod a+t {} \; 2>/dev/null" "Setting sticky bit"
    else
        record_check "$check_id" "Sticky bit on world-writable directories" "PASS" "All world-writable directories have sticky bit" ""
    fi
}

###############################################################################
# Access Control
###############################################################################

cis_access_control() {
    log_info "Configuring access control..."

    # 1.3.1 - Ensure AIDE is installed
    check_id="1.3.1"
    if ! is_package_installed "aide"; then
        record_check "$check_id" "AIDE installation" "FAIL" "AIDE not installed" "Installing AIDE"
        ensure_package "aide"
        if command -v apt-get &> /dev/null; then
            execute_command "aideinit" "Initializing AIDE database"
        else
            execute_command "aide --init && mv /var/lib/aide/aide.db.new.gz /var/lib/aide/aide.db.gz" "Initializing AIDE database"
        fi
    else
        record_check "$check_id" "AIDE installation" "PASS" "AIDE is installed" ""
    fi

    # 1.4.1 - Ensure permissions on bootloader config are configured
    check_id="1.4.1"
    if [[ -f /boot/grub/grub.cfg ]]; then
        perms=$(stat -L -c "%a" /boot/grub/grub.cfg)
        if [[ "$perms" != "400" ]] && [[ "$perms" != "600" ]]; then
            record_check "$check_id" "Bootloader permissions" "FAIL" "Incorrect permissions on grub.cfg" "Setting permissions"
            backup_file "/boot/grub/grub.cfg"
            execute_command "chmod og-rwx /boot/grub/grub.cfg" "Setting bootloader permissions"
            execute_command "chown root:root /boot/grub/grub.cfg" "Setting bootloader ownership"
        else
            record_check "$check_id" "Bootloader permissions" "PASS" "Bootloader permissions correct" ""
        fi
    fi

    # 1.5.1 - Ensure core dumps are restricted
    check_id="1.5.1"
    if ! grep -q "hard core 0" /etc/security/limits.conf 2>/dev/null; then
        record_check "$check_id" "Core dumps restricted" "FAIL" "Core dumps not restricted" "Restricting core dumps"
        execute_command "echo '* hard core 0' >> /etc/security/limits.conf" "Restricting core dumps in limits.conf"
    else
        record_check "$check_id" "Core dumps restricted" "PASS" "Core dumps are restricted" ""
    fi

    if ! grep -q "fs.suid_dumpable = 0" /etc/sysctl.conf /etc/sysctl.d/* 2>/dev/null; then
        execute_command "echo 'fs.suid_dumpable = 0' >> /etc/sysctl.conf" "Setting suid_dumpable"
        execute_command "sysctl -w fs.suid_dumpable=0" "Applying suid_dumpable"
    fi
}

###############################################################################
# System Settings
###############################################################################

cis_system_settings() {
    log_info "Applying system settings..."

    # Create sysctl hardening configuration
    local sysctl_conf="/etc/sysctl.d/99-hardening.conf"

    cat > "$sysctl_conf" << 'EOF'
# Kernel hardening
kernel.dmesg_restrict = 1
kernel.kptr_restrict = 2
kernel.yama.ptrace_scope = 1
kernel.kexec_load_disabled = 1

# Network hardening
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv4.conf.all.secure_redirects = 0
net.ipv4.conf.default.secure_redirects = 0
net.ipv4.conf.all.log_martians = 1
net.ipv4.conf.default.log_martians = 1
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv4.icmp_ignore_bogus_error_responses = 1
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1
net.ipv4.tcp_syncookies = 1
net.ipv6.conf.all.accept_source_route = 0
net.ipv6.conf.default.accept_source_route = 0
net.ipv6.conf.all.accept_redirects = 0
net.ipv6.conf.default.accept_redirects = 0
net.ipv6.conf.all.accept_ra = 0
net.ipv6.conf.default.accept_ra = 0

# Filesystem hardening
fs.protected_hardlinks = 1
fs.protected_symlinks = 1
EOF

    execute_command "sysctl -p $sysctl_conf" "Applying sysctl hardening"
    record_check "3.0.0" "System hardening parameters" "PASS" "Applied kernel and network hardening" ""

    # 1.5.3 - Ensure address space layout randomization (ASLR) is enabled
    check_id="1.5.3"
    if ! grep -q "kernel.randomize_va_space = 2" /etc/sysctl.conf /etc/sysctl.d/* 2>/dev/null; then
        record_check "$check_id" "ASLR enabled" "FAIL" "ASLR not enabled" "Enabling ASLR"
        execute_command "echo 'kernel.randomize_va_space = 2' >> /etc/sysctl.conf" "Enabling ASLR"
        execute_command "sysctl -w kernel.randomize_va_space=2" "Applying ASLR"
    else
        record_check "$check_id" "ASLR enabled" "PASS" "ASLR is enabled" ""
    fi
}

###############################################################################
# User Accounts and Environment
###############################################################################

cis_user_accounts() {
    log_info "Hardening user accounts..."

    # 5.3.1 - Ensure password creation requirements are configured
    check_id="5.3.1"
    if [[ -f /etc/security/pwquality.conf ]]; then
        backup_file "/etc/security/pwquality.conf"

        # Set password quality requirements
        execute_command "sed -i 's/^# minlen =.*/minlen = 14/' /etc/security/pwquality.conf" "Setting minimum password length"
        execute_command "sed -i 's/^# dcredit =.*/dcredit = -1/' /etc/security/pwquality.conf" "Requiring digits in passwords"
        execute_command "sed -i 's/^# ucredit =.*/ucredit = -1/' /etc/security/pwquality.conf" "Requiring uppercase in passwords"
        execute_command "sed -i 's/^# lcredit =.*/lcredit = -1/' /etc/security/pwquality.conf" "Requiring lowercase in passwords"
        execute_command "sed -i 's/^# ocredit =.*/ocredit = -1/' /etc/security/pwquality.conf" "Requiring special chars in passwords"

        record_check "$check_id" "Password requirements" "PASS" "Password quality requirements configured" ""
    else
        record_check "$check_id" "Password requirements" "WARNING" "pwquality.conf not found" ""
    fi

    # 5.4.1.1 - Ensure password expiration is 365 days or less
    check_id="5.4.1.1"
    backup_file "/etc/login.defs"
    execute_command "sed -i 's/^PASS_MAX_DAYS.*/PASS_MAX_DAYS   90/' /etc/login.defs" "Setting password max age"
    execute_command "sed -i 's/^PASS_MIN_DAYS.*/PASS_MIN_DAYS   1/' /etc/login.defs" "Setting password min age"
    execute_command "sed -i 's/^PASS_WARN_AGE.*/PASS_WARN_AGE   7/' /etc/login.defs" "Setting password warning age"
    record_check "$check_id" "Password expiration policy" "PASS" "Password expiration configured" ""

    # 5.4.1.4 - Ensure inactive password lock is 30 days or less
    check_id="5.4.1.4"
    execute_command "useradd -D -f 30" "Setting inactive password lock"
    record_check "$check_id" "Inactive password lock" "PASS" "Inactive accounts locked after 30 days" ""

    # 5.4.5 - Ensure default user umask is 027 or more restrictive
    check_id="5.4.5"
    for file in /etc/bash.bashrc /etc/profile; do
        if [[ -f "$file" ]]; then
            backup_file "$file"
            if ! grep -q "umask 027" "$file" 2>/dev/null; then
                execute_command "echo 'umask 027' >> $file" "Setting umask in $file"
            fi
        fi
    done
    record_check "$check_id" "Default umask" "PASS" "Default umask set to 027" ""
}

###############################################################################
# Network Hardening
###############################################################################

cis_network_hardening() {
    log_info "Applying network hardening..."

    # 3.1.1 - Ensure IP forwarding is disabled
    check_id="3.1.1"
    if ! is_container; then
        execute_command "sysctl -w net.ipv4.ip_forward=0" "Disabling IPv4 forwarding"
        execute_command "sysctl -w net.ipv6.conf.all.forwarding=0" "Disabling IPv6 forwarding"
        record_check "$check_id" "IP forwarding disabled" "PASS" "IP forwarding disabled" ""
    else
        record_check "$check_id" "IP forwarding disabled" "WARNING" "Skipped - running in container" ""
    fi

    # 3.2.1 - Ensure source routed packets are not accepted
    check_id="3.2.1"
    execute_command "sysctl -w net.ipv4.conf.all.accept_source_route=0" "Disabling source routing IPv4"
    execute_command "sysctl -w net.ipv4.conf.default.accept_source_route=0" "Disabling source routing IPv4 default"
    record_check "$check_id" "Source routing disabled" "PASS" "Source routed packets disabled" ""

    # 3.3.3 - Ensure TCP SYN Cookies is enabled
    check_id="3.3.3"
    execute_command "sysctl -w net.ipv4.tcp_syncookies=1" "Enabling TCP SYN cookies"
    record_check "$check_id" "TCP SYN Cookies" "PASS" "TCP SYN Cookies enabled" ""
}

###############################################################################
# Logging and Auditing
###############################################################################

cis_logging_auditing() {
    log_info "Configuring logging and auditing..."

    # 4.1.1.1 - Ensure auditd is installed
    check_id="4.1.1.1"
    if ! is_package_installed "auditd"; then
        record_check "$check_id" "auditd installation" "FAIL" "auditd not installed" "Installing auditd"
        ensure_package "auditd"
    else
        record_check "$check_id" "auditd installation" "PASS" "auditd is installed" ""
    fi

    # 4.1.1.2 - Ensure auditd service is enabled
    check_id="4.1.1.2"
    if service_exists "auditd.service"; then
        execute_command "systemctl enable auditd" "Enabling auditd service"
        record_check "$check_id" "auditd service enabled" "PASS" "auditd service enabled" ""
    fi

    # Configure audit rules
    local audit_rules="/etc/audit/rules.d/hardening.rules"
    cat > "$audit_rules" << 'EOF'
# Audit system calls
-a always,exit -F arch=b64 -S adjtimex -S settimeofday -k time-change
-a always,exit -F arch=b32 -S adjtimex -S settimeofday -S stime -k time-change
-a always,exit -F arch=b64 -S clock_settime -k time-change
-a always,exit -F arch=b32 -S clock_settime -k time-change
-w /etc/localtime -p wa -k time-change

# Audit user/group modifications
-w /etc/group -p wa -k identity
-w /etc/passwd -p wa -k identity
-w /etc/gshadow -p wa -k identity
-w /etc/shadow -p wa -k identity
-w /etc/security/opasswd -p wa -k identity

# Audit network modifications
-a always,exit -F arch=b64 -S sethostname -S setdomainname -k system-locale
-a always,exit -F arch=b32 -S sethostname -S setdomainname -k system-locale
-w /etc/issue -p wa -k system-locale
-w /etc/issue.net -p wa -k system-locale
-w /etc/hosts -p wa -k system-locale
-w /etc/network -p wa -k system-locale

# Audit login/logout
-w /var/log/faillog -p wa -k logins
-w /var/log/lastlog -p wa -k logins
-w /var/log/tallylog -p wa -k logins

# Audit session initiation
-w /var/run/utmp -p wa -k session
-w /var/log/wtmp -p wa -k logins
-w /var/log/btmp -p wa -k logins

# Audit permission modifications
-a always,exit -F arch=b64 -S chmod -S fchmod -S fchmodat -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S chmod -S fchmod -S fchmodat -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b64 -S chown -S fchown -S fchownat -S lchown -F auid>=1000 -F auid!=4294967295 -k perm_mod
-a always,exit -F arch=b32 -S chown -S fchown -S fchownat -S lchown -F auid>=1000 -F auid!=4294967295 -k perm_mod

# Audit sudoers
-w /etc/sudoers -p wa -k scope
-w /etc/sudoers.d/ -p wa -k scope

# Make configuration immutable
-e 2
EOF

    if service_exists "auditd.service"; then
        execute_command "augenrules --load" "Loading audit rules"
        record_check "4.1.2" "Audit rules configured" "PASS" "Comprehensive audit rules configured" ""
    fi

    # Ensure rsyslog is installed and enabled
    check_id="4.2.1.1"
    if ! is_package_installed "rsyslog"; then
        ensure_package "rsyslog"
    fi
    if service_exists "rsyslog.service"; then
        execute_command "systemctl enable rsyslog" "Enabling rsyslog"
        record_check "$check_id" "rsyslog enabled" "PASS" "rsyslog is enabled" ""
    fi
}
