#!/bin/bash

###############################################################################
# Service Management
# Disables insecure and unnecessary services
###############################################################################

# List of potentially insecure or unnecessary services
INSECURE_SERVICES=(
    "telnet.service"
    "rsh.service"
    "rlogin.service"
    "rexec.service"
    "talk.service"
    "ntalk.service"
    "tftp.service"
    "xinetd.service"
    "chargen-dgram.service"
    "chargen-stream.service"
    "daytime-dgram.service"
    "daytime-stream.service"
    "discard-dgram.service"
    "discard-stream.service"
    "echo-dgram.service"
    "echo-stream.service"
    "time-dgram.service"
    "time-stream.service"
    "rpcbind.service"
    "avahi-daemon.service"
    "cups.service"
    "dhcpd.service"
    "slapd.service"
    "nfs-server.service"
    "rpcbind.service"
    "bind9.service"
    "named.service"
    "vsftpd.service"
    "httpd.service"
    "dovecot.service"
    "smbd.service"
    "snmpd.service"
    "rsync.service"
)

manage_insecure_services() {
    log_info "Scanning for insecure services..."

    local disabled_count=0
    local service

    for service in "${INSECURE_SERVICES[@]}"; do
        check_and_disable_service "$service" && ((disabled_count++)) || true
    done

    # Check for specific legacy services
    check_legacy_services

    # Check xinetd services
    check_xinetd_services

    # Disable unnecessary network protocols
    disable_unnecessary_protocols

    log_success "Service management complete. Disabled $disabled_count services."
}

check_and_disable_service() {
    local service="$1"
    local check_id="SVC-$(echo $service | tr '.' '-' | tr 'a-z' 'A-Z')"

    if systemctl list-unit-files | grep -q "^${service}"; then
        local status=$(systemctl is-enabled "$service" 2>/dev/null || echo "disabled")
        local active=$(systemctl is-active "$service" 2>/dev/null || echo "inactive")

        if [[ "$status" != "disabled" ]] || [[ "$active" == "active" ]]; then
            record_check "$check_id" "Disable $service" "FAIL" "$service is $status and $active" "Disabling service"

            if [[ "$active" == "active" ]]; then
                execute_command "systemctl stop $service" "Stopping $service"
            fi

            execute_command "systemctl disable $service" "Disabling $service"
            execute_command "systemctl mask $service" "Masking $service"

            log_warning "Disabled insecure service: $service"
            return 0
        else
            record_check "$check_id" "Disable $service" "PASS" "$service is already disabled" ""
        fi
    fi

    return 1
}

check_legacy_services() {
    log_info "Checking for legacy services..."

    # 2.1.1 - Ensure chargen services are not enabled
    check_id="2.1.1"
    local chargen_enabled=false
    for svc in chargen-dgram chargen-stream; do
        if systemctl is-enabled "$svc" 2>/dev/null | grep -q "enabled"; then
            chargen_enabled=true
            execute_command "systemctl disable $svc" "Disabling $svc"
        fi
    done

    if [[ "$chargen_enabled" == true ]]; then
        record_check "$check_id" "Chargen services disabled" "FAIL" "Chargen services were enabled" "Disabled"
    else
        record_check "$check_id" "Chargen services disabled" "PASS" "Chargen services not enabled" ""
    fi

    # 2.1.2 - Ensure daytime services are not enabled
    check_id="2.1.2"
    local daytime_enabled=false
    for svc in daytime-dgram daytime-stream; do
        if systemctl is-enabled "$svc" 2>/dev/null | grep -q "enabled"; then
            daytime_enabled=true
            execute_command "systemctl disable $svc" "Disabling $svc"
        fi
    done

    if [[ "$daytime_enabled" == true ]]; then
        record_check "$check_id" "Daytime services disabled" "FAIL" "Daytime services were enabled" "Disabled"
    else
        record_check "$check_id" "Daytime services disabled" "PASS" "Daytime services not enabled" ""
    fi

    # 2.1.6 - Ensure tftp server is not enabled
    check_id="2.1.6"
    if systemctl is-enabled tftp 2>/dev/null | grep -q "enabled"; then
        record_check "$check_id" "TFTP server disabled" "FAIL" "TFTP server was enabled" "Disabling"
        execute_command "systemctl disable tftp" "Disabling TFTP"
        execute_command "systemctl mask tftp" "Masking TFTP"
    else
        record_check "$check_id" "TFTP server disabled" "PASS" "TFTP server not enabled" ""
    fi

    # 2.1.7 - Ensure xinetd is not enabled
    check_id="2.1.7"
    if systemctl is-enabled xinetd 2>/dev/null | grep -q "enabled"; then
        record_check "$check_id" "xinetd disabled" "FAIL" "xinetd was enabled" "Disabling"
        execute_command "systemctl disable xinetd" "Disabling xinetd"
        execute_command "systemctl mask xinetd" "Masking xinetd"
    else
        record_check "$check_id" "xinetd disabled" "PASS" "xinetd not enabled" ""
    fi
}

check_xinetd_services() {
    if [[ -d /etc/xinetd.d ]]; then
        log_info "Checking xinetd services..."

        local xinetd_services=$(find /etc/xinetd.d/ -type f 2>/dev/null)

        if [[ -n "$xinetd_services" ]]; then
            log_warning "Found xinetd service configurations:"

            while IFS= read -r service_file; do
                local service_name=$(basename "$service_file")

                # Disable service in xinetd
                if grep -q "disable.*=.*no" "$service_file"; then
                    backup_file "$service_file"
                    execute_command "sed -i 's/disable.*=.*no/disable = yes/' $service_file" "Disabling $service_name in xinetd"
                    log_warning "Disabled xinetd service: $service_name"
                fi
            done <<< "$xinetd_services"

            record_check "XINETD-001" "xinetd services" "WARNING" "xinetd services found and disabled" ""
        fi
    fi
}

disable_unnecessary_protocols() {
    log_info "Disabling unnecessary network protocols..."

    # 3.4.1 - Ensure DCCP is disabled
    check_id="3.4.1"
    if ! grep -q "install dccp /bin/true" /etc/modprobe.d/* 2>/dev/null; then
        record_check "$check_id" "Disable DCCP" "FAIL" "DCCP not disabled" "Disabling DCCP"
        execute_command "echo 'install dccp /bin/true' > /etc/modprobe.d/dccp.conf" "Disabling DCCP"
        execute_command "rmmod dccp 2>/dev/null || true" "Removing DCCP module"
    else
        record_check "$check_id" "Disable DCCP" "PASS" "DCCP disabled" ""
    fi

    # 3.4.2 - Ensure SCTP is disabled
    check_id="3.4.2"
    if ! grep -q "install sctp /bin/true" /etc/modprobe.d/* 2>/dev/null; then
        record_check "$check_id" "Disable SCTP" "FAIL" "SCTP not disabled" "Disabling SCTP"
        execute_command "echo 'install sctp /bin/true' > /etc/modprobe.d/sctp.conf" "Disabling SCTP"
        execute_command "rmmod sctp 2>/dev/null || true" "Removing SCTP module"
    else
        record_check "$check_id" "Disable SCTP" "PASS" "SCTP disabled" ""
    fi

    # 3.4.3 - Ensure RDS is disabled
    check_id="3.4.3"
    if ! grep -q "install rds /bin/true" /etc/modprobe.d/* 2>/dev/null; then
        record_check "$check_id" "Disable RDS" "FAIL" "RDS not disabled" "Disabling RDS"
        execute_command "echo 'install rds /bin/true' > /etc/modprobe.d/rds.conf" "Disabling RDS"
        execute_command "rmmod rds 2>/dev/null || true" "Removing RDS module"
    else
        record_check "$check_id" "Disable RDS" "PASS" "RDS disabled" ""
    fi

    # 3.4.4 - Ensure TIPC is disabled
    check_id="3.4.4"
    if ! grep -q "install tipc /bin/true" /etc/modprobe.d/* 2>/dev/null; then
        record_check "$check_id" "Disable TIPC" "FAIL" "TIPC not disabled" "Disabling TIPC"
        execute_command "echo 'install tipc /bin/true' > /etc/modprobe.d/tipc.conf" "Disabling TIPC"
        execute_command "rmmod tipc 2>/dev/null || true" "Removing TIPC module"
    else
        record_check "$check_id" "Disable TIPC" "PASS" "TIPC disabled" ""
    fi

    # Disable Bluetooth if not needed
    check_id="3.4.5"
    if ! is_container; then
        if lsmod | grep -q "^bluetooth"; then
            record_check "$check_id" "Disable Bluetooth" "WARNING" "Bluetooth module loaded" "Consider disabling if not needed"
            if ! grep -q "install bluetooth /bin/true" /etc/modprobe.d/* 2>/dev/null; then
                execute_command "echo 'install bluetooth /bin/true' > /etc/modprobe.d/bluetooth.conf" "Disabling Bluetooth"
                log_warning "Bluetooth disabled. Remove /etc/modprobe.d/bluetooth.conf if needed."
            fi
        else
            record_check "$check_id" "Disable Bluetooth" "PASS" "Bluetooth not loaded" ""
        fi
    fi

    # Disable USB storage if not needed (be careful with this)
    check_id="3.4.6"
    if [[ "${DISABLE_USB_STORAGE:-false}" == "true" ]]; then
        if ! grep -q "install usb-storage /bin/true" /etc/modprobe.d/* 2>/dev/null; then
            record_check "$check_id" "Disable USB storage" "WARNING" "USB storage not disabled" "Disabling USB storage"
            execute_command "echo 'install usb-storage /bin/true' > /etc/modprobe.d/usb-storage.conf" "Disabling USB storage"
            log_warning "USB storage disabled. Remove /etc/modprobe.d/usb-storage.conf if needed."
        else
            record_check "$check_id" "Disable USB storage" "PASS" "USB storage disabled" ""
        fi
    else
        record_check "$check_id" "Disable USB storage" "PASS" "USB storage policy: not enforced" ""
    fi
}

list_running_services() {
    log_info "Listing running services..."

    echo ""
    echo "Currently running network services:"
    echo "======================================"

    # List listening network services
    if command -v ss &> /dev/null; then
        ss -tulpn | grep LISTEN
    elif command -v netstat &> /dev/null; then
        netstat -tulpn | grep LISTEN
    else
        log_warning "Neither ss nor netstat available"
    fi

    echo ""
    echo "Enabled systemd services:"
    echo "========================="
    systemctl list-unit-files --type=service --state=enabled | grep -v "^$" | head -20

    echo ""
}

audit_service_permissions() {
    log_info "Auditing service file permissions..."

    # Check systemd service file permissions
    local service_files=$(find /etc/systemd/system /usr/lib/systemd/system -name "*.service" 2>/dev/null)

    if [[ -n "$service_files" ]]; then
        while IFS= read -r service_file; do
            local perms=$(stat -c "%a" "$service_file")

            # Service files should not be world-writable
            if [[ $perms -gt 644 ]]; then
                log_warning "Insecure permissions on $service_file: $perms"
                execute_command "chmod 644 $service_file" "Fixing permissions on $service_file"
            fi
        done <<< "$service_files"
    fi

    record_check "SVC-PERMS" "Service file permissions" "PASS" "Service file permissions audited" ""
}
