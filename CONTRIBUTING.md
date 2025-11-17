# Contributing to Linux System Hardening Automation Script

Thank you for your interest in contributing! This document provides guidelines for contributing to the project.

## Code of Conduct

- Be respectful and inclusive
- Focus on constructive feedback
- Help others learn and grow
- Maintain professional communication

## How to Contribute

### Reporting Bugs

1. Check if the bug has already been reported in Issues
2. If not, create a new issue with:
   - Clear, descriptive title
   - Steps to reproduce
   - Expected behavior
   - Actual behavior
   - System information (OS, version, etc.)
   - Relevant log excerpts

### Suggesting Enhancements

1. Check if the enhancement has been suggested
2. Create a new issue describing:
   - The problem you're trying to solve
   - Your proposed solution
   - Any alternatives you've considered
   - How it benefits users

### Pull Requests

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Make your changes following our coding standards
4. Test your changes thoroughly
5. Commit your changes (`git commit -m 'Add amazing feature'`)
6. Push to the branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

## Coding Standards

### Shell Script Style

- Use bash 4.0+ features
- Follow Google's Shell Style Guide
- Use meaningful variable names
- Add comments for complex logic
- Keep functions focused and single-purpose

### Function Template

```bash
# Brief description of what the function does
#
# Arguments:
#   $1 - Description of first argument
#   $2 - Description of second argument
#
# Returns:
#   0 on success, non-zero on failure
function_name() {
    local arg1="$1"
    local arg2="$2"

    # Function implementation

    return 0
}
```

### Check Implementation

When adding new security checks:

```bash
check_id="MODULE-###"  # Use appropriate module prefix and unique number
if [[ condition_is_secure ]]; then
    record_check "$check_id" "Check title" "PASS" "Description" ""
else
    record_check "$check_id" "Check title" "FAIL" "Description" "Remediation steps"
    log_warning "Detailed message about the issue"
fi
```

### Module Prefixes

- `CIS-` or `#.#.#` - CIS Benchmark checks
- `AUDIT-` - General audit checks
- `SVC-` - Service-related checks
- `FW-` - Firewall checks
- `NET-` - Network checks
- `FS-` - Filesystem checks

## Testing

### Manual Testing

Test your changes on:
- [ ] Ubuntu 20.04/22.04
- [ ] Debian 10/11
- [ ] CentOS 8 Stream
- [ ] RHEL 8/9

Test modes:
- [ ] `--audit-only`
- [ ] `--dry-run`
- [ ] Full hardening
- [ ] Individual modules

### Test Cases

Include tests for:
- Success cases
- Failure cases
- Edge cases
- Error handling
- Rollback scenarios

## Documentation

### Code Documentation

- Add comments for complex logic
- Document function parameters and return values
- Include usage examples for new features

### User Documentation

- Update README.md for new features
- Add examples to EXAMPLES.md
- Update configuration file comments
- Add entries to CHANGELOG.md

## Commit Messages

Follow conventional commits format:

```
type(scope): brief description

Longer description if needed.

- Bullet points for multiple changes
- Reference issues: Fixes #123
```

Types:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (formatting)
- `refactor`: Code refactoring
- `test`: Test additions/changes
- `chore`: Maintenance tasks

Examples:
```
feat(firewall): add support for nftables

fix(audit): correct SUID file detection
Fixes #42

docs(readme): add installation instructions for Fedora
```

## Security Considerations

### Security-Critical Changes

For changes affecting security:
1. Explain the security benefit
2. Document any risks
3. Provide rollback procedures
4. Test thoroughly in isolated environment

### Disclosure

If you discover a security vulnerability:
1. **DO NOT** create a public issue
2. Email security details privately
3. Wait for confirmation before disclosure
4. Allow time for fix development and deployment

## Review Process

1. Automated checks must pass
2. Code review by maintainer(s)
3. Testing on multiple distributions
4. Documentation review
5. Final approval and merge

## Questions?

- Open a discussion in GitHub Discussions
- Check existing issues and documentation
- Ask in pull request comments

## Recognition

Contributors will be recognized in:
- README.md Contributors section
- Release notes
- Git commit history

Thank you for contributing to making Linux systems more secure! 🔒
