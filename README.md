# Infrastructure Serveur de Messagerie ADSR (`adsr.fssm.ma`)

Infrastructure de messagerie auto-hébergée sous **Ubuntu Server 24.04 LTS** : DNS faisant autorité (SPF/DMARC), SMTP/IMAP/POP3, quotas disque, durcissement (Fail2ban, UFW), composants antivirus/antispam, Webmail Roundcube, supervision et sauvegardes vérifiées par SHA-256.

Projet du module **Administration des Systèmes et Réseaux (ADSR)** - Licence ISI, Faculté des Sciences Semlalia Marrakech (FSSM), Université Cadi Ayyad (2026-2027).

---

## Briques Techniques

- **DNS (Bind9)** : zones directe `adsr.fssm.ma` et inverse `56.168.192.in-addr.arpa` ; enregistrements NS, MX, A, PTR, SPF (`v=spf1 mx ip4:192.168.56.10 -all`) et DMARC (`p=reject`).
- **MTA (Postfix)** : SMTP (25), soumission (587), authentification SASL via Dovecot, protection contre le relais ouvert, livraison Maildir.
- **MDA & Quotas (Dovecot)** : IMAP/IMAPS (143/993), POP3/POP3S (110/995), authentification système PAM, quotas ext4 par utilisateur (450 Mo souple / 500 Mo stricte).
- **Sécurité** : Fail2ban (jails `postfix`, `postfix-sasl`, `dovecot`), règles UFW (`firewall.rules`), SpamAssassin, ClamAV et Amavis installés et testés individuellement.
- **Webmail & Exploitation** : Roundcube sur Apache2, `mail-monitor.sh` (services, `mail.log`, zombies, quotas), sauvegarde quotidienne `tar.gz` + SHA-256 via timer systemd (rétention 7 jours).

---

## Spécifications Réseau & Système

| Paramètre | Valeur |
|---|---|
| Système d'exploitation | Ubuntu Server 24.04 LTS |
| Nom d'hôte (FQDN) | `mail.adsr.fssm.ma` |
| Domaine de messagerie | `adsr.fssm.ma` |
| Adresse IPv4 (Host-Only) | `192.168.56.10/24` |
| Comptes de test | `admin_mail`, `etudiant1`, `etudiant2` |

## Services & Ports

| Service | Port(s) | Remarque |
|---|---|---|
| SSH | 22 | |
| DNS (Bind9) | 53 TCP/UDP | |
| SMTP (Postfix) | 25 | |
| Submission (Postfix) | 587 | |
| IMAP / IMAPS | 143 / 993 | |
| POP3 / POP3S | 110 / 995 | |
| HTTP (Roundcube) | 80 | Pas de TLS |

---

## Structure du Dépôt

```plaintext
adsr-mail-server/
├── configs/
│   ├── bind9/          # named.conf.local, db.adsr.fssm.ma, db.192.168.56
│   ├── dovecot/        # 10-auth.conf, 10-mail.conf, 10-master.conf
│   ├── postfix/        # main.cf, master.cf
│   ├── roundcube/      # config.inc.php
│   └── security/       # jail.local (Fail2ban), firewall.rules (UFW)
├── docs/
│   └── SECURITY.md     # Documentation de la couche sécurité
├── scripts/
│   ├── 01_setup_dns_mta.sh      # Bind9 + Postfix
│   ├── 02_setup_mda_users.sh    # Dovecot + quotas disque
│   ├── 03_setup_security.sh     # Config Fail2ban + vérification des services de filtrage
│   ├── 04_setup_webmail.sh      # Roundcube + Apache2 + timer de sauvegarde
│   ├── add_mail_user.sh         # Création d'un compte + quota
│   ├── mail-monitor.sh          # Supervision (services, logs, zombies, quotas)
│   └── mail-backup.sh           # Sauvegarde Maildir + /etc avec SHA-256
├── systemd/
│   ├── mail-backup.service      # Unité oneshot
│   └── mail-backup.timer        # Quotidien à 02h00 (Persistent=true)
├── tests/
│   └── test_mta_dns.sh          # Tests DNS, ports et livraison SMTP locale
├── .gitignore
└── README.md
```

---

## Prérequis

- VM Ubuntu Server 24.04 avec interface **Host-Only** en `192.168.56.10/24`
- Accès `sudo` et connexion Internet (`apt`)
- Pour `03_setup_security.sh` : paquets déjà installés (le script ne fait que vérifier) :

  ```bash
  sudo apt install -y fail2ban ufw spamassassin spamd clamav-daemon amavisd-new
  ```

---

## Installation & Déploiement

```bash
git clone https://github.com/py-amine/adsr-mail-server.git
cd adsr-mail-server
chmod +x scripts/*.sh tests/*.sh
```

1. **DNS + SMTP :**

   ```bash
   sudo ./scripts/01_setup_dns_mta.sh
   ```

2. **Dovecot, comptes et quotas :**

   ```bash
   sudo ./scripts/02_setup_mda_users.sh
   sudo ./scripts/add_mail_user.sh etudiant1
   ```

3. **Sécurité (Fail2ban) :**

   ```bash
   sudo ./scripts/03_setup_security.sh
   sudo bash configs/security/firewall.rules   # active UFW (à lancer après vérification des ports)
   ```

4. **Webmail, supervision et sauvegarde (timer activé par le script) :**

   ```bash
   sudo ./scripts/04_setup_webmail.sh
   ```

---

## Tests & Diagnostics

```bash
sudo ./tests/test_mta_dns.sh        # DNS, ports, livraison SMTP locale
sudo ./scripts/mail-monitor.sh      # services, logs, zombies, quotas
sudo fail2ban-client status
sudo ufw status verbose
systemctl list-timers mail-backup.timer
```

**Antivirus (ClamAV)** :

```bash
printf '%s' 'X5O!P%@AP[4\PZX54(P^)7CC)7}$EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*' > /tmp/eicar.txt
clamscan /tmp/eicar.txt             # attendu : Eicar-Test-Signature FOUND
```

**Webmail** : <http://192.168.56.10/roundcube/> depuis la machine hôte.

---

## Limitations connues

- Intégration Amavis ↔ Postfix à finaliser (`content_filter`, ports 10024/10025).
- Webmail en HTTP, pas de TLS sur Postfix/Apache ; Dovecot autorise l'authentification en clair.
- La clé `des_key` de Roundcube est à régénérer et ne doit pas être versionnée.
- Environnement de laboratoire : changer les mots de passe des comptes de test.
