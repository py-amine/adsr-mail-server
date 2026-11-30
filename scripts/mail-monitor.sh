#!/usr/bin/env bash
# =====================================================================
# mail-monitor.sh - Supervision du serveur de messagerie (ADSR / ISI)
# Usage : sudo ./mail-monitor.sh        Env : QUOTA_THRESHOLD=80
# Exit  : 0 = OK, 1 = au moins une alerte
# =====================================================================
set -u
LOG=/var/log/mail.log
QUOTA_THRESHOLD=${QUOTA_THRESHOLD:-80}     # % du quota soft
SERVICES=(postfix dovecot bind9 fail2ban apache2 spamd clamav-daemon)
ALERTS=0

R=$'\e[31m'; G=$'\e[32m'; Y=$'\e[33m'; B=$'\e[1;36m'; N=$'\e[0m'
title() { printf "\n${B}=== %s ===${N}\n" "$1"; }

[[ $EUID -eq 0 ]] || { echo "Lancer avec sudo (lecture de $LOG et repquota)."; exit 2; }
echo "Rapport de supervision - $(hostname) - $(date '+%F %T')"

# ---------- 1. Etat des demons ----------
title "1. Etat des demons (systemctl)"
for s in "${SERVICES[@]}"; do
  if ! systemctl cat "$s.service" &>/dev/null; then
    printf "%-16s ${Y}%s${N}\n" "$s" "NON INSTALLE"
  elif systemctl is-active --quiet "$s"; then
    printf "%-16s ${G}%s${N}\n" "$s" "ACTIF"
  else
    printf "%-16s ${R}%s${N}\n" "$s" "INACTIF"; ALERTS=$((ALERTS+1))
  fi
done

# ---------- 2. Statistiques de trafic ----------
title "2. Statistiques de trafic ($LOG)"
if [[ -r $LOG ]]; then
  recu=$(grep -c 'postfix/qmgr.*from=<.*size=' "$LOG")
  livre=$(grep -c 'status=sent' "$LOG")
  diff=$(grep -c 'status=deferred' "$LOG")
  rebond=$(grep -c 'status=bounced' "$LOG")
  rejet=$(grep -c 'NOQUEUE: reject' "$LOG")
  imap=$(grep -c 'imap-login: Login' "$LOG")
  echecs=$(grep -c 'auth failed' "$LOG")
  printf "Mails recus/traites : %s\nMails delivres      : %s\nMails differes      : %s\nMails rebondis      : %s\nMails rejetes       : %s\nConnexions IMAP OK  : %s\nEchecs d'auth       : %s\n" \
         "$recu" "$livre" "$diff" "$rebond" "$rejet" "$imap" "$echecs"
  if (( echecs > 0 )); then
    echo "Top IP en echec d'authentification :"
    grep 'auth failed' "$LOG" | grep -oP 'rip=\K[0-9.]+' | sort | uniq -c | sort -rn | head -3
  fi
  (( rejet + rebond > 50 )) && { echo "${R}ALERTE : taux de rejets eleve${N}"; ALERTS=$((ALERTS+1)); }
else
  echo "${R}$LOG illisible (rsyslog installe ?)${N}"; ALERTS=$((ALERTS+1))
fi
echo "File d'attente Postfix : $(postqueue -p 2>/dev/null | tail -n1)"

# ---------- 3. Processus zombies ----------
title "3. Detection de zombies (ps)"
zomb=$(ps -eo pid,ppid,stat,comm | awk '$3 ~ /^Z/')
if [[ -n $zomb ]]; then
  echo "${R}Zombies detectes :${N}"; echo "PID PPID STAT COMMAND"; echo "$zomb"
  ALERTS=$((ALERTS+1))
else
  echo "${G}Aucun zombie${N}"
fi

# ---------- 4. Quotas disque ----------
title "4. Quotas disque (seuil ${QUOTA_THRESHOLD}%)"
rep=$(repquota -u /home 2>/dev/null)
if [[ -n $rep ]]; then
  echo "$rep" | awk -v t="$QUOTA_THRESHOLD" '
    NF>=5 && $1!~/^(\*\*\*|Block|User|-)/ && $4>0 {
      p=$3*100/$4
      st=(p>=t)?"ALERTE":"ok"
      printf "%-14s utilise=%-8d soft=%-8d (%5.1f%%) %s\n",$1,$3,$4,p,st
      if (p>=t) bad=1 }
    END { exit bad }'
  [[ $? -eq 1 ]] && ALERTS=$((ALERTS+1))
else
  echo "${Y}Quotas non actifs sur /home - usage des Maildir (du) :${N}"
  du -sk /home/*/Maildir 2>/dev/null | awk '{printf "%-35s %d Ko\n",$2,$1}'
fi

# ---------- Resume ----------
title "Resume"
if (( ALERTS == 0 )); then echo "${G}Tout est OK${N}"; exit 0
else echo "${R}$ALERTS alerte(s) detectee(s)${N}"; exit 1; fi
