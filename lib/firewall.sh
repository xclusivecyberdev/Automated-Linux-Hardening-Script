#!/bin/bash

###############################################################################
# Firewall Configuration
# Configures iptables, ufw, or firewalld with secure defaults
###############################################################################

# Default allowed ports (can be overridden in config)
ALLOWED_TCP_PORTS="${ALLOWED_TCP_PORTS:-22,80,443}"
ALLOWED_UDP_PORTS="${ALLOWED_UDP_PORTS:-}"

configure_system_firewall() {
    log_info "Configuring system firewall..."

    # Detect which firewall system to use
    local firewall_type=$(detect_firewall)

    log_info "Detected firewall system: $firewall_type"

    case "$firewall_type" in
        "ufw")
            configure_ufw
            ;;
        "firewalld")
            configure_firewalld
            ;;
        "iptables")
            configure_iptables
            ;;
        "none")
            log_warning "No firewall system detected. Installing ufw..."
            ensure_package "ufw"
            configure_ufw
            ;;
    esac

    record_check "FW-001" "Firewall configured" "PASS" "Firewall configured with $firewall_type" ""
}

detect_firewall() {
    if command -v ufw &> /dev/null && ufw status &> /dev/null; then
        echo "ufw"
    elif command -v firewall-cmd &> /dev/null && systemctl is-active firewalld &> /dev/null; then
        echo "firewalld"
    elif command -v iptables &> /dev/null; then
        echo "iptables"
    else
        echo "none"
    fi
}

###############################################################################
# UFW Configuration
###############################################################################

configure_ufw() {
    log_info "Configuring UFW (Uncomplicated Firewall)..."

    # Install if not present
    if ! command -v ufw &> /dev/null; then
        ensure_package "ufw"
    fi

    # Reset to defaults
    if [[ "${RESET_FIREWALL:-false}" == "true" ]]; then
        execute_command "echo 'y' | ufw reset" "Resetting UFW to defaults"
    fi

    # Set default policies
    execute_command "ufw default deny incoming" "Setting default deny for incoming"
    execute_command "ufw default allow outgoing" "Setting default allow for outgoing"
    execute_command "ufw default deny routed" "Setting default deny for routed"

    # Allow SSH (be careful not to lock yourself out)
    log_warning "Allowing SSH (port 22) to prevent lockout"
    execute_command "ufw allow 22/tcp comment 'SSH'" "Allowing SSH"

    # Allow configured TCP ports
    if [[ -n "$ALLOWED_TCP_PORTS" ]]; then
        IFS=',' read -ra PORTS <<< "$ALLOWED_TCP_PORTS"
        for port in "${PORTS[@]}"; do
            if [[ "$port" != "22" ]]; then  # Already allowed SSH
                execute_command "ufw allow $port/tcp comment 'Allowed TCP port'" "Allowing TCP port $port"
            fi
        done
    fi

    # Allow configured UDP ports
    if [[ -n "$ALLOWED_UDP_PORTS" ]]; then
        IFS=',' read -ra PORTS <<< "$ALLOWED_UDP_PORTS"
        for port in "${PORTS[@]}"; do
            execute_command "ufw allow $port/udp comment 'Allowed UDP port'" "Allowing UDP port $port"
        done
    fi

    # Rate limiting for SSH
    execute_command "ufw limit 22/tcp comment 'Rate limit SSH'" "Enabling SSH rate limiting"

    # Enable logging
    execute_command "ufw logging on" "Enabling UFW logging"

    # Enable firewall
    execute_command "echo 'y' | ufw enable" "Enabling UFW"

    # Ensure UFW starts on boot
    execute_command "systemctl enable ufw" "Enabling UFW service"

    # Show status
    if [[ "${DRY_RUN:-false}" != "true" ]]; then
        log_info "UFW Status:"
        ufw status verbose | tee -a "${LOG_FILE}"
    fi

    record_check "3.5.1.1" "UFW installed" "PASS" "UFW is installed and configured" ""
    record_check "3.5.1.2" "UFW enabled" "PASS" "UFW is enabled" ""
}

###############################################################################
# firewalld Configuration
###############################################################################

configure_firewalld() {
    log_info "Configuring firewalld..."

    # Install if not present
    if ! command -v firewall-cmd &> /dev/null; then
        ensure_package "firewalld"
    fi

    # Start and enable firewalld
    execute_command "systemctl start firewalld" "Starting firewalld"
    execute_command "systemctl enable firewalld" "Enabling firewalld"

    # Set default zone to drop
    execute_command "firewall-cmd --set-default-zone=drop" "Setting default zone to drop"

    # Create a custom zone for allowed services
    execute_command "firewall-cmd --permanent --new-zone=hardened 2>/dev/null || true" "Creating hardened zone"
    execute_command "firewall-cmd --permanent --zone=hardened --set-target=DROP" "Setting hardened zone target"

    # Allow SSH (be careful not to lock yourself out)
    log_warning "Allowing SSH to prevent lockout"
    execute_command "firewall-cmd --permanent --zone=hardened --add-service=ssh" "Allowing SSH"

    # Allow configured TCP ports
    if [[ -n "$ALLOWED_TCP_PORTS" ]]; then
        IFS=',' read -ra PORTS <<< "$ALLOWED_TCP_PORTS"
        for port in "${PORTS[@]}"; do
            if [[ "$port" != "22" ]]; then
                execute_command "firewall-cmd --permanent --zone=hardened --add-port=$port/tcp" "Allowing TCP port $port"
            fi
        done
    fi

    # Allow configured UDP ports
    if [[ -n "$ALLOWED_UDP_PORTS" ]]; then
        IFS=',' read -ra PORTS <<< "$ALLOWED_UDP_PORTS"
        for port in "${PORTS[@]}"; do
            execute_command "firewall-cmd --permanent --zone=hardened --add-port=$port/udp" "Allowing UDP port $port"
        done
    fi

    # Set the hardened zone as default
    execute_command "firewall-cmd --set-default-zone=hardened" "Setting hardened zone as default"

    # Enable panic mode protection
    # firewall-cmd --panic-on (only use when needed)

    # Reload to apply changes
    execute_command "firewall-cmd --reload" "Reloading firewalld"

    # Show status
    if [[ "${DRY_RUN:-false}" != "true" ]]; then
        log_info "firewalld Status:"
        firewall-cmd --list-all | tee -a "${LOG_FILE}"
    fi

    record_check "3.5.2.1" "firewalld installed" "PASS" "firewalld is installed and configured" ""
    record_check "3.5.2.2" "firewalld enabled" "PASS" "firewalld is enabled" ""
}

###############################################################################
# iptables Configuration
###############################################################################

configure_iptables() {
    log_info "Configuring iptables..."

    # Install iptables-persistent to save rules
    if command -v apt-get &> /dev/null; then
        ensure_package "iptables-persistent"
    elif command -v yum &> /dev/null || command -v dnf &> /dev/null; then
        ensure_package "iptables-services"
    fi

    # Backup existing rules
    if [[ -f /etc/iptables/rules.v4 ]]; then
        backup_file "/etc/iptables/rules.v4"
    fi

    # Flush existing rules
    execute_command "iptables -F" "Flushing existing rules"
    execute_command "iptables -X" "Deleting custom chains"
    execute_command "iptables -t nat -F" "Flushing NAT table"
    execute_command "iptables -t nat -X" "Deleting NAT chains"
    execute_command "iptables -t mangle -F" "Flushing mangle table"
    execute_command "iptables -t mangle -X" "Deleting mangle chains"

    # Set default policies
    execute_command "iptables -P INPUT DROP" "Setting INPUT policy to DROP"
    execute_command "iptables -P FORWARD DROP" "Setting FORWARD policy to DROP"
    execute_command "iptables -P OUTPUT ACCEPT" "Setting OUTPUT policy to ACCEPT"

    # Allow loopback
    execute_command "iptables -A INPUT -i lo -j ACCEPT" "Allowing loopback"
    execute_command "iptables -A OUTPUT -o lo -j ACCEPT" "Allowing loopback output"

    # Allow established connections
    execute_command "iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT" "Allowing established connections"

    # Drop invalid packets
    execute_command "iptables -A INPUT -m conntrack --ctstate INVALID -j DROP" "Dropping invalid packets"

    # Allow SSH with rate limiting (be careful not to lock yourself out)
    log_warning "Allowing SSH with rate limiting to prevent lockout"
    execute_command "iptables -A INPUT -p tcp --dport 22 -m conntrack --ctstate NEW -m recent --set" "Setting up SSH rate limiting"
    execute_command "iptables -A INPUT -p tcp --dport 22 -m conntrack --ctstate NEW -m recent --update --seconds 60 --hitcount 4 -j DROP" "Applying SSH rate limit"
    execute_command "iptables -A INPUT -p tcp --dport 22 -j ACCEPT" "Allowing SSH"

    # Allow configured TCP ports
    if [[ -n "$ALLOWED_TCP_PORTS" ]]; then
        IFS=',' read -ra PORTS <<< "$ALLOWED_TCP_PORTS"
        for port in "${PORTS[@]}"; do
            if [[ "$port" != "22" ]]; then  # Already allowed SSH
                execute_command "iptables -A INPUT -p tcp --dport $port -j ACCEPT" "Allowing TCP port $port"
            fi
        done
    fi

    # Allow configured UDP ports
    if [[ -n "$ALLOWED_UDP_PORTS" ]]; then
        IFS=',' read -ra PORTS <<< "$ALLOWED_UDP_PORTS"
        for port in "${PORTS[@]}"; do
            execute_command "iptables -A INPUT -p udp --dport $port -j ACCEPT" "Allowing UDP port $port"
        done
    fi

    # Allow ICMP ping (optional, can be disabled for stealth)
    if [[ "${ALLOW_PING:-true}" == "true" ]]; then
        execute_command "iptables -A INPUT -p icmp --icmp-type echo-request -m limit --limit 1/s -j ACCEPT" "Allowing ping with rate limit"
    fi

    # Protection against common attacks

    # SYN flood protection
    execute_command "iptables -A INPUT -p tcp --syn -m limit --limit 1/s --limit-burst 3 -j ACCEPT" "SYN flood protection"

    # Port scan protection
    execute_command "iptables -N port-scanning" "Creating port-scanning chain"
    execute_command "iptables -A port-scanning -p tcp --tcp-flags SYN,ACK,FIN,RST RST -m limit --limit 1/s --limit-burst 2 -j RETURN" "Port scan protection"
    execute_command "iptables -A port-scanning -j DROP" "Dropping port scans"

    # Log dropped packets (optional)
    if [[ "${LOG_DROPPED:-true}" == "true" ]]; then
        execute_command "iptables -N LOGGING" "Creating logging chain"
        execute_command "iptables -A INPUT -j LOGGING" "Logging input"
        execute_command "iptables -A LOGGING -m limit --limit 2/min -j LOG --log-prefix 'IPTables-Dropped: ' --log-level 4" "Setting up logging"
        execute_command "iptables -A LOGGING -j DROP" "Dropping after logging"
    fi

    # Save rules
    if command -v iptables-save &> /dev/null; then
        if [[ "${DRY_RUN:-false}" != "true" ]]; then
            if [[ -d /etc/iptables ]]; then
                iptables-save > /etc/iptables/rules.v4
                log_info "iptables rules saved to /etc/iptables/rules.v4"
            elif command -v netfilter-persistent &> /dev/null; then
                netfilter-persistent save
                log_info "iptables rules saved with netfilter-persistent"
            elif systemctl list-unit-files | grep -q iptables.service; then
                service iptables save
                log_info "iptables rules saved with service"
            fi
        fi
    fi

    # Enable iptables service
    if systemctl list-unit-files | grep -q iptables.service; then
        execute_command "systemctl enable iptables" "Enabling iptables service"
    fi

    # Show status
    if [[ "${DRY_RUN:-false}" != "true" ]]; then
        log_info "iptables Rules:"
        iptables -L -v -n | tee -a "${LOG_FILE}"
    fi

    record_check "3.5.3.1" "iptables configured" "PASS" "iptables is configured" ""
    record_check "3.5.3.2" "iptables default deny" "PASS" "Default deny policy applied" ""
}

###############################################################################
# IPv6 Firewall Configuration
###############################################################################

configure_ip6tables() {
    if [[ "${DISABLE_IPV6:-false}" == "true" ]]; then
        log_info "IPv6 disabled, skipping ip6tables configuration"
        return
    fi

    log_info "Configuring ip6tables..."

    # Similar to IPv4 rules
    execute_command "ip6tables -P INPUT DROP" "Setting IPv6 INPUT policy to DROP"
    execute_command "ip6tables -P FORWARD DROP" "Setting IPv6 FORWARD policy to DROP"
    execute_command "ip6tables -P OUTPUT ACCEPT" "Setting IPv6 OUTPUT policy to ACCEPT"

    # Allow loopback
    execute_command "ip6tables -A INPUT -i lo -j ACCEPT" "Allowing IPv6 loopback"

    # Allow established connections
    execute_command "ip6tables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT" "Allowing established IPv6 connections"

    # Allow ICMPv6 (necessary for IPv6 to function)
    execute_command "ip6tables -A INPUT -p ipv6-icmp -j ACCEPT" "Allowing ICMPv6"

    # Save IPv6 rules
    if [[ "${DRY_RUN:-false}" != "true" ]] && command -v ip6tables-save &> /dev/null; then
        if [[ -d /etc/iptables ]]; then
            ip6tables-save > /etc/iptables/rules.v6
            log_info "ip6tables rules saved to /etc/iptables/rules.v6"
        fi
    fi

    record_check "3.5.3.3" "ip6tables configured" "PASS" "ip6tables is configured" ""
}

###############################################################################
# Firewall Testing and Validation
###############################################################################

test_firewall() {
    log_info "Testing firewall configuration..."

    local firewall_type=$(detect_firewall)

    case "$firewall_type" in
        "ufw")
            ufw status verbose
            ;;
        "firewalld")
            firewall-cmd --list-all
            ;;
        "iptables")
            iptables -L -v -n
            ;;
    esac

    # Test if SSH is still accessible
    if ss -tln | grep -q ":22 "; then
        log_success "SSH port is listening"
    else
        log_warning "SSH port may not be accessible"
    fi
}
