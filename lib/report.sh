#!/bin/bash

###############################################################################
# Report Generation Module
# Generates compliance reports in various formats
###############################################################################

generate_report() {
    local format="${1:-html}"

    log_info "Generating $format report..."

    case "$format" in
        "html")
            generate_html_report
            ;;
        "json")
            generate_json_report
            ;;
        "text"|"txt")
            generate_text_report
            ;;
        *)
            log_error "Unknown report format: $format"
            log_info "Supported formats: html, json, text"
            return 1
            ;;
    esac
}

###############################################################################
# HTML Report Generation
###############################################################################

generate_html_report() {
    local report_file="${REPORT_DIR}/compliance-report-$(date +%Y%m%d-%H%M%S).html"

    log_info "Generating HTML report: $report_file"

    # Read data from results file
    local hostname=$(jq -r '.hostname' "${RESULTS_FILE}")
    local os=$(jq -r '.os' "${RESULTS_FILE}")
    local kernel=$(jq -r '.kernel' "${RESULTS_FILE}")
    local scan_date=$(jq -r '.scan_date' "${RESULTS_FILE}")
    local total=$(jq '.summary.total' "${RESULTS_FILE}")
    local passed=$(jq '.summary.passed' "${RESULTS_FILE}")
    local failed=$(jq '.summary.failed' "${RESULTS_FILE}")
    local warnings=$(jq '.summary.warnings' "${RESULTS_FILE}")

    # Calculate compliance percentage
    local compliance=0
    if [[ $total -gt 0 ]]; then
        compliance=$((passed * 100 / total))
    fi

    # Generate HTML
    cat > "$report_file" << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Linux System Hardening Compliance Report</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, Cantarell, sans-serif;
            line-height: 1.6;
            color: #333;
            background: #f5f5f5;
            padding: 20px;
        }

        .container {
            max-width: 1200px;
            margin: 0 auto;
            background: white;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
            border-radius: 8px;
            overflow: hidden;
        }

        .header {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 40px;
            text-align: center;
        }

        .header h1 {
            font-size: 2.5em;
            margin-bottom: 10px;
        }

        .header p {
            font-size: 1.1em;
            opacity: 0.9;
        }

        .summary {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: 20px;
            padding: 40px;
            background: #f9f9f9;
        }

        .summary-card {
            background: white;
            padding: 25px;
            border-radius: 8px;
            box-shadow: 0 2px 5px rgba(0,0,0,0.1);
            text-align: center;
        }

        .summary-card h3 {
            color: #666;
            font-size: 0.9em;
            text-transform: uppercase;
            letter-spacing: 1px;
            margin-bottom: 10px;
        }

        .summary-card .value {
            font-size: 2.5em;
            font-weight: bold;
            margin: 10px 0;
        }

        .compliance-score {
            grid-column: 1 / -1;
        }

        .compliance-score .value {
            font-size: 4em;
        }

        .score-excellent { color: #10b981; }
        .score-good { color: #3b82f6; }
        .score-fair { color: #f59e0b; }
        .score-poor { color: #ef4444; }

        .status-pass { color: #10b981; }
        .status-fail { color: #ef4444; }
        .status-warning { color: #f59e0b; }

        .system-info {
            padding: 40px;
            background: white;
        }

        .system-info h2 {
            margin-bottom: 20px;
            color: #667eea;
            border-bottom: 2px solid #667eea;
            padding-bottom: 10px;
        }

        .info-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
            gap: 15px;
            margin-top: 20px;
        }

        .info-item {
            padding: 15px;
            background: #f9f9f9;
            border-radius: 5px;
            border-left: 3px solid #667eea;
        }

        .info-item strong {
            display: block;
            color: #666;
            font-size: 0.85em;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            margin-bottom: 5px;
        }

        .checks {
            padding: 40px;
        }

        .checks h2 {
            margin-bottom: 20px;
            color: #667eea;
            border-bottom: 2px solid #667eea;
            padding-bottom: 10px;
        }

        .check-filters {
            margin: 20px 0;
            display: flex;
            gap: 10px;
            flex-wrap: wrap;
        }

        .filter-btn {
            padding: 8px 16px;
            border: 2px solid #ddd;
            background: white;
            border-radius: 20px;
            cursor: pointer;
            font-size: 0.9em;
            transition: all 0.3s;
        }

        .filter-btn:hover {
            border-color: #667eea;
            color: #667eea;
        }

        .filter-btn.active {
            background: #667eea;
            color: white;
            border-color: #667eea;
        }

        .check-item {
            background: white;
            border: 1px solid #e5e5e5;
            border-radius: 8px;
            padding: 20px;
            margin-bottom: 15px;
            transition: all 0.3s;
        }

        .check-item:hover {
            box-shadow: 0 4px 12px rgba(0,0,0,0.1);
        }

        .check-header {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 10px;
        }

        .check-id {
            font-family: 'Courier New', monospace;
            font-size: 0.85em;
            color: #666;
            background: #f0f0f0;
            padding: 3px 8px;
            border-radius: 3px;
        }

        .check-status {
            padding: 5px 15px;
            border-radius: 20px;
            font-weight: bold;
            font-size: 0.85em;
            text-transform: uppercase;
        }

        .check-status.pass {
            background: #d1fae5;
            color: #065f46;
        }

        .check-status.fail {
            background: #fee2e2;
            color: #991b1b;
        }

        .check-status.warning {
            background: #fef3c7;
            color: #92400e;
        }

        .check-title {
            font-weight: bold;
            font-size: 1.1em;
            margin-bottom: 8px;
            color: #333;
        }

        .check-description {
            color: #666;
            margin-bottom: 8px;
        }

        .check-remediation {
            background: #fffbeb;
            border-left: 3px solid #f59e0b;
            padding: 10px;
            margin-top: 10px;
            border-radius: 3px;
            font-size: 0.9em;
        }

        .check-remediation strong {
            color: #92400e;
        }

        .footer {
            background: #f9f9f9;
            padding: 20px 40px;
            text-align: center;
            color: #666;
            font-size: 0.9em;
        }

        @media print {
            body {
                background: white;
                padding: 0;
            }

            .container {
                box-shadow: none;
            }

            .check-item {
                page-break-inside: avoid;
            }

            .filter-btn {
                display: none;
            }
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>🔒 Linux System Hardening Report</h1>
            <p>Compliance & Security Audit</p>
        </div>

        <div class="summary">
            <div class="summary-card compliance-score">
                <h3>Compliance Score</h3>
                <div class="value COMPLIANCE_CLASS">COMPLIANCE_SCORE%</div>
            </div>
            <div class="summary-card">
                <h3>Total Checks</h3>
                <div class="value">TOTAL_CHECKS</div>
            </div>
            <div class="summary-card">
                <h3>Passed</h3>
                <div class="value status-pass">PASSED_CHECKS</div>
            </div>
            <div class="summary-card">
                <h3>Failed</h3>
                <div class="value status-fail">FAILED_CHECKS</div>
            </div>
            <div class="summary-card">
                <h3>Warnings</h3>
                <div class="value status-warning">WARNING_CHECKS</div>
            </div>
        </div>

        <div class="system-info">
            <h2>System Information</h2>
            <div class="info-grid">
                <div class="info-item">
                    <strong>Hostname</strong>
                    HOSTNAME_VALUE
                </div>
                <div class="info-item">
                    <strong>Operating System</strong>
                    OS_VALUE
                </div>
                <div class="info-item">
                    <strong>Kernel Version</strong>
                    KERNEL_VALUE
                </div>
                <div class="info-item">
                    <strong>Scan Date</strong>
                    SCAN_DATE_VALUE
                </div>
            </div>
        </div>

        <div class="checks">
            <h2>Security Checks</h2>

            <div class="check-filters">
                <button class="filter-btn active" onclick="filterChecks('all')">All</button>
                <button class="filter-btn" onclick="filterChecks('PASS')">Passed</button>
                <button class="filter-btn" onclick="filterChecks('FAIL')">Failed</button>
                <button class="filter-btn" onclick="filterChecks('WARNING')">Warnings</button>
            </div>

            <div id="checks-container">
                CHECKS_PLACEHOLDER
            </div>
        </div>

        <div class="footer">
            <p>Generated by Linux System Hardening Automation Script</p>
            <p>Report generated on SCAN_DATE_VALUE</p>
        </div>
    </div>

    <script>
        function filterChecks(status) {
            const checks = document.querySelectorAll('.check-item');
            const buttons = document.querySelectorAll('.filter-btn');

            buttons.forEach(btn => btn.classList.remove('active'));
            event.target.classList.add('active');

            checks.forEach(check => {
                if (status === 'all' || check.dataset.status === status) {
                    check.style.display = 'block';
                } else {
                    check.style.display = 'none';
                }
            });
        }
    </script>
</body>
</html>
EOF

    # Determine compliance class
    local compliance_class="score-poor"
    if [[ $compliance -ge 90 ]]; then
        compliance_class="score-excellent"
    elif [[ $compliance -ge 75 ]]; then
        compliance_class="score-good"
    elif [[ $compliance -ge 50 ]]; then
        compliance_class="score-fair"
    fi

    # Replace placeholders
    sed -i "s/COMPLIANCE_SCORE/$compliance/g" "$report_file"
    sed -i "s/COMPLIANCE_CLASS/$compliance_class/g" "$report_file"
    sed -i "s/TOTAL_CHECKS/$total/g" "$report_file"
    sed -i "s/PASSED_CHECKS/$passed/g" "$report_file"
    sed -i "s/FAILED_CHECKS/$failed/g" "$report_file"
    sed -i "s/WARNING_CHECKS/$warnings/g" "$report_file"
    sed -i "s/HOSTNAME_VALUE/$hostname/g" "$report_file"
    sed -i "s/OS_VALUE/$os/g" "$report_file"
    sed -i "s/KERNEL_VALUE/$kernel/g" "$report_file"
    sed -i "s/SCAN_DATE_VALUE/$scan_date/g" "$report_file"

    # Generate checks HTML
    local checks_html=""
    local checks=$(jq -c '.checks[]' "${RESULTS_FILE}")

    while IFS= read -r check; do
        local check_id=$(echo "$check" | jq -r '.id')
        local check_title=$(echo "$check" | jq -r '.title')
        local check_status=$(echo "$check" | jq -r '.status')
        local check_desc=$(echo "$check" | jq -r '.description')
        local check_rem=$(echo "$check" | jq -r '.remediation')

        local status_class=$(echo "$check_status" | tr '[:upper:]' '[:lower:]')

        checks_html+="<div class=\"check-item\" data-status=\"$check_status\">"
        checks_html+="<div class=\"check-header\">"
        checks_html+="<span class=\"check-id\">$check_id</span>"
        checks_html+="<span class=\"check-status $status_class\">$check_status</span>"
        checks_html+="</div>"
        checks_html+="<div class=\"check-title\">$check_title</div>"
        checks_html+="<div class=\"check-description\">$check_desc</div>"

        if [[ -n "$check_rem" ]] && [[ "$check_rem" != "null" ]] && [[ "$check_rem" != "" ]]; then
            checks_html+="<div class=\"check-remediation\"><strong>Remediation:</strong> $check_rem</div>"
        fi

        checks_html+="</div>"
    done <<< "$checks"

    # Insert checks HTML
    sed -i "s|CHECKS_PLACEHOLDER|$checks_html|g" "$report_file"

    log_success "HTML report generated: $report_file"
    echo ""
    echo -e "${GREEN}HTML Report:${NC} file://$report_file"
    echo ""
}

###############################################################################
# JSON Report Generation
###############################################################################

generate_json_report() {
    local report_file="${REPORT_DIR}/compliance-report-$(date +%Y%m%d-%H%M%S).json"

    log_info "Generating JSON report: $report_file"

    # The results file is already in JSON format, so we can just copy it
    cp "${RESULTS_FILE}" "$report_file"

    # Optionally, prettify it
    if command -v jq &> /dev/null; then
        local temp_file=$(mktemp)
        jq '.' "$report_file" > "$temp_file" && mv "$temp_file" "$report_file"
    fi

    log_success "JSON report generated: $report_file"
    echo ""
    echo -e "${GREEN}JSON Report:${NC} $report_file"
    echo ""
}

###############################################################################
# Text Report Generation
###############################################################################

generate_text_report() {
    local report_file="${REPORT_DIR}/compliance-report-$(date +%Y%m%d-%H%M%S).txt"

    log_info "Generating text report: $report_file"

    # Read data from results file
    local hostname=$(jq -r '.hostname' "${RESULTS_FILE}")
    local os=$(jq -r '.os' "${RESULTS_FILE}")
    local kernel=$(jq -r '.kernel' "${RESULTS_FILE}")
    local scan_date=$(jq -r '.scan_date' "${RESULTS_FILE}")
    local total=$(jq '.summary.total' "${RESULTS_FILE}")
    local passed=$(jq '.summary.passed' "${RESULTS_FILE}")
    local failed=$(jq '.summary.failed' "${RESULTS_FILE}")
    local warnings=$(jq '.summary.warnings' "${RESULTS_FILE}")

    # Calculate compliance percentage
    local compliance=0
    if [[ $total -gt 0 ]]; then
        compliance=$((passed * 100 / total))
    fi

    # Generate text report
    cat > "$report_file" << EOF
================================================================================
                    LINUX SYSTEM HARDENING REPORT
                    Compliance & Security Audit
================================================================================

SYSTEM INFORMATION
------------------
Hostname:         $hostname
Operating System: $os
Kernel Version:   $kernel
Scan Date:        $scan_date

SUMMARY
-------
Total Checks:     $total
Passed:           $passed
Failed:           $failed
Warnings:         $warnings
Compliance Score: $compliance%

================================================================================
DETAILED RESULTS
================================================================================

EOF

    # Add checks
    local checks=$(jq -c '.checks[]' "${RESULTS_FILE}")

    while IFS= read -r check; do
        local check_id=$(echo "$check" | jq -r '.id')
        local check_title=$(echo "$check" | jq -r '.title')
        local check_status=$(echo "$check" | jq -r '.status')
        local check_desc=$(echo "$check" | jq -r '.description')
        local check_rem=$(echo "$check" | jq -r '.remediation')

        cat >> "$report_file" << EOF
[$check_status] $check_id - $check_title
Description: $check_desc
EOF

        if [[ -n "$check_rem" ]] && [[ "$check_rem" != "null" ]] && [[ "$check_rem" != "" ]]; then
            cat >> "$report_file" << EOF
Remediation: $check_rem
EOF
        fi

        echo "" >> "$report_file"
    done <<< "$checks"

    # Footer
    cat >> "$report_file" << EOF
================================================================================
End of Report
Generated by Linux System Hardening Automation Script
================================================================================
EOF

    log_success "Text report generated: $report_file"
    echo ""
    echo -e "${GREEN}Text Report:${NC} $report_file"
    echo ""
}
