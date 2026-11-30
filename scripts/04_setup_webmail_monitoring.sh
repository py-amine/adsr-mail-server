#!/bin/bash
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y apache2 roundcube roundcube-sqlite3 php-intl php-mbstring php-xml php-curl

mkdir -p /var/lib/roundcube/db
chown -R www-data:www-data /var/lib/roundcube/db
cp "${REPO_ROOT}/configs/roundcube/config.inc.php" /etc/roundcube/config.inc.php
chown root:www-data /etc/roundcube/config.inc.php
chmod 640 /etc/roundcube/config.inc.php

cat << 'APEOF' > /etc/apache2/conf-available/roundcube.conf
Alias /roundcube /var/lib/roundcube/public_html

<Directory /var/lib/roundcube/public_html>
  Options +FollowSymLinks
  AllowOverride All
  Require all granted
</Directory>
APEOF

a2enconf roundcube
a2enmod rewrite
systemctl enable --now apache2
systemctl restart apache2

cp "${REPO_ROOT}/scripts/adsr_backup.sh" /usr/local/bin/adsr_backup.sh
cp "${REPO_ROOT}/scripts/adsr_monitor.sh" /usr/local/bin/adsr_monitor.sh
chmod +x /usr/local/bin/adsr_backup.sh /usr/local/bin/adsr_monitor.sh
echo "0 2 * * * root /usr/local/bin/adsr_backup.sh >> /var/log/adsr_backup.log 2>&1" > /etc/cron.d/adsr-mail-backup
/usr/local/bin/adsr_backup.sh
