#!/bin/bash

# ==========================================
# ADSR PROJECT
# Member 3 - Security, Firewall and Filtering
# Script: 03_setup_security.sh
# ==========================================

set -euo pipefail

# Require administrator privileges
if [ "$EUID" -ne 0 ]; then
    echo "Error: Run this script with sudo."
    exit 1
fi

# Locate project directory
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

SECURITY_DIR="$PROJECT_DIR/configs/security"
JAIL_CONFIG="$SECURITY_DIR/jail.local"
FIREWALL_CONFIG="$SECURITY_DIR/firewall.rules"
FAIL2BAN_CONFIG="/etc/fail2ban/jail.d/99-adsr.local"

echo "===================================="
echo " ADSR - Security Setup"
echo "===================================="

# Check configuration files
for file in "$JAIL_CONFIG" "$FIREWALL_CONFIG"; do
    if [ ! -f "$file" ]; then
        echo "Error: Missing file: $file"
        exit 1
    fi
done

# Check required commands
for command in fail2ban-client ufw; do
    if ! command -v "$command" >/dev/null 2>&1; then
        echo "Error: $command is not installed."
        exit 1
    fi
done

# Install Fail2ban configuration
echo "[1/4] Installing Fail2ban configuration..."

mkdir -p /etc/fail2ban/jail.d

if [ -f "$FAIL2BAN_CONFIG" ]; then
    cp "$FAIL2BAN_CONFIG" "$FAIL2BAN_CONFIG.bak"
    echo "Previous configuration backed up."
fi

cp "$JAIL_CONFIG" "$FAIL2BAN_CONFIG"

# Validate configuration
echo "[2/4] Validating Fail2ban configuration..."

if ! fail2ban-client -t; then
    echo "Error: Fail2ban configuration validation failed."
    exit 1
fi

# Restart and verify Fail2ban
echo "[3/4] Restarting Fail2ban..."

systemctl restart fail2ban

if ! systemctl is-active --quiet fail2ban; then
    echo "Error: Fail2ban is not running."
    exit 1
fi

echo "Fail2ban is active."

# Check content-filtering services
echo "[4/4] Checking content-filtering services..."

for service in spamd clamav-daemon clamav-freshclam amavis; do
    if systemctl is-active --quiet "$service"; then
        echo "[OK] $service is active."
    else
        echo "[WARNING] $service is not active."
    fi
done

echo ""
echo "Security configuration installed successfully."
echo "UFW remains inactive: firewall activation requires final network review."
echo "Postfix and Dovecot jails remain disabled until mail services are installed."
