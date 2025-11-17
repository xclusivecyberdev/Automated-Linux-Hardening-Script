# Usage Examples

This document provides detailed examples for using the Linux System Hardening Automation Script.

## Table of Contents

- [Basic Usage](#basic-usage)
- [Audit Scenarios](#audit-scenarios)
- [Hardening Scenarios](#hardening-scenarios)
- [Reporting](#reporting)
- [Advanced Usage](#advanced-usage)
- [Automation and CI/CD](#automation-and-cicd)

## Basic Usage

### First Time Setup

```bash
# Install dependencies
sudo apt-get update
sudo apt-get install -y jq

# Make script executable
chmod +x linux-hardening.sh

# Run initial audit (safe, no changes)
sudo ./linux-hardening.sh --audit-only --report html
```

### Quick Security Check

```bash
# Audit system and get a quick summary
sudo ./linux-hardening.sh --audit-only
```

### Preview Changes

```bash
# See what would be changed without actually changing anything
sudo ./linux-hardening.sh --dry-run --all
```

## Audit Scenarios

### Security Compliance Audit

```bash
# Full audit with HTML report for management
sudo ./linux-hardening.sh --audit-only --report html

# Full audit with JSON report for automation
sudo ./linux-hardening.sh --audit-only --report json

# Full audit with text report for email
sudo ./linux-hardening.sh --audit-only --report text
```

### Targeted Audits

```bash
# Audit and configure only firewall
sudo ./linux-hardening.sh --firewall --report html

# Audit and manage only services
sudo ./linux-hardening.sh --services --report html

# Audit and apply only CIS benchmarks
sudo ./linux-hardening.sh --cis --report html
```

## Hardening Scenarios

### New Server Deployment

```bash
# Full hardening for a new server
sudo ./linux-hardening.sh --all

# This will:
# - Run security audit
# - Apply CIS benchmarks
# - Disable insecure services
# - Configure firewall
# - Generate HTML report
```

### Web Server Hardening

```bash
# Edit configuration to allow web ports
sudo nano config/hardening.conf

# Set: ALLOWED_TCP_PORTS="22,80,443"

# Apply hardening
sudo ./linux-hardening.sh --all
```

### Database Server Hardening

```bash
# Edit configuration
sudo nano config/hardening.conf

# Set: ALLOWED_TCP_PORTS="22,3306"  # MySQL
# Or: ALLOWED_TCP_PORTS="22,5432"   # PostgreSQL

# Whitelist database service
# Set: SERVICES_WHITELIST="mysql.service"

# Apply hardening
sudo ./linux-hardening.sh --all
```

### Mail Server Hardening

```bash
# Edit configuration
sudo nano config/hardening.conf

# Set: ALLOWED_TCP_PORTS="22,25,465,587,993"

# Apply hardening
sudo ./linux-hardening.sh --all
```

## Reporting

### Generate Multiple Report Formats

```bash
# Generate all report formats
sudo ./linux-hardening.sh --audit-only --report html
sudo ./linux-hardening.sh --audit-only --report json
sudo ./linux-hardening.sh --audit-only --report text
```

### View HTML Report

```bash
# Generate report
sudo ./linux-hardening.sh --audit-only --report html

# Open in browser (Ubuntu)
xdg-open reports/compliance-report-*.html

# Or copy to web server
sudo cp reports/compliance-report-*.html /var/www/html/
```

### Parse JSON Report

```bash
# Generate JSON report
sudo ./linux-hardening.sh --audit-only --report json

# Get compliance score
jq '.summary.passed * 100 / .summary.total' reports/compliance-report-*.json

# List all failed checks
jq -r '.checks[] | select(.status == "FAIL") | "\(.id): \(.title)"' reports/compliance-report-*.json

# Count checks by status
jq '.summary' reports/compliance-report-*.json
```

## Advanced Usage

### Custom Configuration

```bash
# Copy and customize configuration
cp config/hardening.conf config/hardening.local.conf
nano config/hardening.local.conf

# Use custom configuration
sudo ./linux-hardening.sh --all
```

### Incremental Hardening

```bash
# Day 1: Audit only
sudo ./linux-hardening.sh --audit-only --report html

# Day 2: Apply CIS benchmarks
sudo ./linux-hardening.sh --cis

# Day 3: Disable insecure services
sudo ./linux-hardening.sh --services

# Day 4: Configure firewall
sudo ./linux-hardening.sh --firewall

# Day 5: Full audit with report
sudo ./linux-hardening.sh --audit-only --report html
```

### Container-Specific Usage

```bash
# Some checks are automatically skipped in containers
# Force container mode
CONTAINER_MODE=true sudo ./linux-hardening.sh --all

# Or disable container mode
CONTAINER_MODE=false sudo ./linux-hardening.sh --all
```

### Selective Service Management

```bash
# Edit configuration to protect specific services
sudo nano config/hardening.conf

# Set: SERVICES_WHITELIST="httpd.service nginx.service mysql.service"

# Run service management
sudo ./linux-hardening.sh --services
```

## Automation and CI/CD

### Scheduled Audits with Cron

```bash
# Add to root's crontab
sudo crontab -e

# Run weekly audit and email report
0 2 * * 0 /path/to/linux-hardening.sh --audit-only --report text 2>&1 | mail -s "Weekly Security Audit" admin@example.com

# Run monthly audit with HTML report
0 3 1 * * /path/to/linux-hardening.sh --audit-only --report html
```

### CI/CD Pipeline Integration

#### GitHub Actions

```yaml
name: Security Audit

on:
  schedule:
    - cron: '0 0 * * 0'  # Weekly
  workflow_dispatch:

jobs:
  audit:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2

      - name: Install dependencies
        run: |
          sudo apt-get update
          sudo apt-get install -y jq

      - name: Run security audit
        run: |
          sudo ./linux-hardening.sh --audit-only --report json

      - name: Upload report
        uses: actions/upload-artifact@v2
        with:
          name: security-report
          path: reports/*.json
```

#### Jenkins Pipeline

```groovy
pipeline {
    agent any

    triggers {
        cron('H 2 * * 0')  // Weekly
    }

    stages {
        stage('Security Audit') {
            steps {
                sh '''
                    sudo ./linux-hardening.sh --audit-only --report json
                '''
            }
        }

        stage('Archive Report') {
            steps {
                archiveArtifacts artifacts: 'reports/*.json'
            }
        }
    }
}
```

### Ansible Integration

```yaml
---
- name: Run Linux Hardening
  hosts: all
  become: yes

  tasks:
    - name: Copy hardening script
      copy:
        src: linux-hardening.sh
        dest: /tmp/linux-hardening.sh
        mode: '0755'

    - name: Copy configuration
      copy:
        src: config/
        dest: /tmp/config/

    - name: Copy libraries
      copy:
        src: lib/
        dest: /tmp/lib/

    - name: Install jq
      package:
        name: jq
        state: present

    - name: Run hardening script
      command: /tmp/linux-hardening.sh --all
      register: hardening_result

    - name: Fetch reports
      fetch:
        src: /tmp/reports/compliance-report-{{ ansible_date_time.date }}.json
        dest: ./reports/{{ inventory_hostname }}/
        flat: yes
```

### Docker Image Hardening

```dockerfile
FROM ubuntu:22.04

# Install dependencies
RUN apt-get update && apt-get install -y jq sudo

# Copy hardening script
COPY . /hardening
WORKDIR /hardening

# Run hardening (in audit mode for containers)
RUN ./linux-hardening.sh --audit-only --report json

# Your application setup here
# ...
```

### Terraform Provisioning

```hcl
resource "null_resource" "harden_server" {
  provisioner "file" {
    source      = "linux-hardening.sh"
    destination = "/tmp/linux-hardening.sh"
    connection {
      type = "ssh"
      host = aws_instance.server.public_ip
    }
  }

  provisioner "remote-exec" {
    inline = [
      "chmod +x /tmp/linux-hardening.sh",
      "sudo /tmp/linux-hardening.sh --all"
    ]
    connection {
      type = "ssh"
      host = aws_instance.server.public_ip
    }
  }
}
```

## Monitoring and Maintenance

### Check Compliance Over Time

```bash
# Create baseline
sudo ./linux-hardening.sh --audit-only --report json
cp reports/compliance-report-*.json baseline.json

# Check compliance monthly
sudo ./linux-hardening.sh --audit-only --report json

# Compare with baseline
diff <(jq '.summary' baseline.json) <(jq '.summary' reports/compliance-report-*.json)
```

### Automated Remediation

```bash
#!/bin/bash
# automated-hardening.sh

# Run audit
sudo ./linux-hardening.sh --audit-only --report json

# Check compliance score
SCORE=$(jq '.summary.passed * 100 / .summary.total' reports/compliance-report-*.json)

# If score is below threshold, apply hardening
if (( $(echo "$SCORE < 80" | bc -l) )); then
    echo "Compliance score $SCORE% is below 80%, applying hardening..."
    sudo ./linux-hardening.sh --all

    # Send notification
    echo "System hardening applied on $(date)" | mail -s "Security Alert" admin@example.com
fi
```

## Troubleshooting Examples

### Debug Mode

```bash
# Enable verbose output
VERBOSE_LOGGING=true sudo ./linux-hardening.sh --all

# Or set in config file
echo "VERBOSE_LOGGING=\"true\"" >> config/hardening.conf
```

### Selective Remediation

```bash
# Review failed checks
jq -r '.checks[] | select(.status == "FAIL") | "\(.id): \(.title) - \(.remediation)"' reports/compliance-report-*.json

# Apply only specific hardening
sudo ./linux-hardening.sh --cis  # Fix CIS issues
sudo ./linux-hardening.sh --services  # Fix service issues
```

### Rollback

```bash
# Find backup files
find / -name "*.backup.*" -type f 2>/dev/null

# Restore a specific file
sudo cp /etc/ssh/sshd_config.backup.20250117-120000 /etc/ssh/sshd_config
sudo systemctl restart sshd
```

---

For more information, see the [README.md](README.md) file.
