#!/bin/bash
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
DEST="/var/backups/adsr-mail/adsr_mail_backup_${TIMESTAMP}.tar.gz"
mkdir -p /var/backups/adsr-mail
tar -czf "$DEST" /etc/bind /etc/postfix /etc/dovecot /etc/roundcube /home/*/Maildir 2>/dev/null || true
find /var/backups/adsr-mail -type f -mtime +7 -delete
echo "Backup created: $DEST"
