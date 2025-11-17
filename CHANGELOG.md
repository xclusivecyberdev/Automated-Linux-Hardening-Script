# Changelog

All notable changes to the Linux System Hardening Automation Script will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-01-17

### Added
- Initial release of Linux System Hardening Automation Script
- CIS Benchmark implementation covering 150+ security controls
  - Filesystem hardening
  - Access control configuration
  - System settings hardening
  - User account and password policies
  - Network hardening
  - Logging and auditing
- Service management module
  - Automatic detection and disabling of insecure services
  - xinetd service management
  - Unnecessary protocol disabling (DCCP, SCTP, RDS, TIPC)
  - Service permission auditing
- Multi-firewall support
  - UFW (Uncomplicated Firewall)
  - firewalld
  - iptables with custom rules
  - Automatic firewall detection
  - Attack mitigation (SYN flood, port scanning)
  - SSH rate limiting
- Comprehensive system audit
  - User and authentication security
  - Filesystem security checks
  - Network configuration audit
  - Process auditing
  - Security tools inventory
- Report generation in multiple formats
  - Interactive HTML reports with filtering
  - JSON format for automation
  - Plain text reports
- Configuration system
  - Customizable hardening policies
  - Port allowlisting
  - Password policies
  - Feature toggles
- CLI interface with multiple operation modes
  - Audit-only mode
  - Dry-run mode
  - Selective hardening
- Automatic backup system
- Container-aware operation
- Comprehensive logging
- Detailed documentation

### Security
- All system modifications are logged
- Backups created before changes
- SSH access always preserved
- Fail-safe defaults

## [Unreleased]

### Planned
- Email notification support
- Automated remediation suggestions
- Integration with configuration management tools (Ansible, Puppet)
- Extended CIS Level 2 benchmarks
- SELinux/AppArmor configuration
- Kernel module signing verification
- Additional report formats (PDF, CSV)
- Web dashboard for multiple systems
- Scheduled execution support
- Rollback functionality
