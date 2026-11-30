#!/usr/bin/env bash
# 04_setup_webmail.sh - Apache + Roundcube + deploiement scripts supervision/backup
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Lancer avec sudo"; exit 1; }
REPO="$(cd "$(dirname "$0")/.." && pwd)"
export DEBIAN_FRONTEND=noninteractive

echo "[1/5] Installation Apache + PHP + Roundcube (SQLite)"
echo "roundcube-core roundcube/dbconfig-install boolean true" | debconf-set-selections
echo "roundcube-core roundcube/database-type select sqlite3"  | debconf-set-selections
apt-get update -y
apt-get install -y apache2 libapache2-mod-php php-sqlite3 roundcube roundcube-sqlite3 roundcube-plugins

echo "[2/5] Configuration Roundcube (IMAP/SMTP locaux)"
CONF=/etc/roundcube/config.inc.php
cp -n "$CONF" "$CONF.orig"
sed -i '/# --- ADSR ---/,$d' "$CONF"
cat >> "$CONF" <<'EOF'
# --- ADSR ---
$config['imap_host']    = 'localhost:143';
$config['default_host'] = 'localhost';
$config['smtp_host']    = 'localhost:25';
$config['smtp_user']    = '';
$config['smtp_pass']    = '';
$config['product_name'] = 'Webmail ADSR - adsr.fssm.ma';
EOF

echo "[3/5] Activation du site"
a2enconf roundcube >/dev/null
systemctl enable --now apache2
systemctl reload apache2

echo "[4/5] Deploiement des scripts de supervision/sauvegarde"
install -m 755 "$REPO/scripts/mail-monitor.sh" "$REPO/scripts/mail-backup.sh" /usr/local/bin/
cp "$REPO"/systemd/mail-backup.{service,timer} /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now mail-backup.timer

echo "[5/5] Termine -> http://localhost/roundcube  (utilisateur: etudiant1)"

