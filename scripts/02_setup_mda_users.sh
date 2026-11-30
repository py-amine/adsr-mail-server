#!/bin/bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "[1/5] Installing Dovecot (IMAP/POP3) and disk quota tools..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y dovecot-core dovecot-imapd dovecot-pop3d quota

echo "[2/5] Deploying Dovecot Maildir, Auth, and SASL Master configs..."
cp "${REPO_ROOT}/configs/dovecot/10-mail.conf" /etc/dovecot/conf.d/10-mail.conf
cp "${REPO_ROOT}/configs/dovecot/10-auth.conf" /etc/dovecot/conf.d/10-auth.conf
cp "${REPO_ROOT}/configs/dovecot/10-master.conf" /etc/dovecot/conf.d/10-master.conf

echo "[3/5] Preparing /etc/skel/Maildir and filesystem usrquota..."
mkdir -p /etc/skel/Maildir/{cur,new,tmp}
if ! grep -q "usrquota" /etc/fstab; then
    cp /etc/fstab /root/fstab.bak
    sed -i '/[[:space:]]\/[[:space:]]/s/defaults/defaults,usrquota/' /etc/fstab
    mount -o remount /
    quotacheck -vgumf / || true
    quotaon -v / || true
fi

echo "[4/5] Creating project mail users with 500MB quotas..."
for U in admin_mail etudiant1 etudiant2; do
    id -u "$U" &>/dev/null || useradd -m -s /bin/bash "$U"
    mkdir -p /home/"$U"/Maildir/{cur,new,tmp}
    chown -R "$U":"$U" /home/"$U"/Maildir
    setquota -u "$U" 450000 500000 0 0 / 2>/dev/null || true
done
echo "etudiant1:Passer123!" | chpasswd
echo "etudiant2:Passer123!" | chpasswd
echo "admin_mail:Passer123!" | chpasswd

echo "[5/5] Validating and restarting Dovecot..."
doveconf -n > /dev/null
systemctl enable --now dovecot
systemctl restart dovecot
echo "Dovecot MDA, SASL & Quotas setup complete!"
