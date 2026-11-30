#!/bin/bash
echo "=========================================="
echo "   ADSR MAIL SERVER HEALTH & MONITORING   "
echo "=========================================="
echo "--- Services Status ---"
for svc in named postfix dovecot apache2; do
    printf "%-12s : %s\n" "$svc" "$(systemctl is-active $svc)"
done
echo ""
echo "--- Postfix Mail Queue ---"
postqueue -p | tail -n 2
echo ""
echo "--- Disk & User Quotas ---"
df -h / | tail -n 1
repquota -a 2>/dev/null | grep -E 'Utilisateur|admin_mail|etudiant' || true
echo ""
echo "--- Recent Mail Log Activity (Last 5 lines) ---"
tail -n 5 /var/log/mail.log 2>/dev/null || journalctl -u postfix -u dovecot -n 5 --no-pager
