#!/usr/bin/env bash
# =====================================================================
# mail-backup.sh - Sauvegarde des boites Maildir + /etc (ADSR / ISI)
# =====================================================================
set -uo pipefail
BACKUP_DIR=${BACKUP_DIR:-/var/backups/mail}
RETENTION_DAYS=${RETENTION_DAYS:-7}
STAMP=$(date +%Y%m%d_%H%M%S)
ARCHIVE="$BACKUP_DIR/mail-backup_$(hostname)_${STAMP}.tar.gz"

log() { echo "[$(date '+%F %T')] $*"; logger -t mail-backup "$*"; }
[[ $EUID -eq 0 ]] || { echo "Doit etre execute en root"; exit 1; }

mkdir -p "$BACKUP_DIR" && chmod 700 "$BACKUP_DIR"
log "Debut de la sauvegarde -> $ARCHIVE"

# Liste des Maildir (chemins relatifs a /)
mapfile -t MAILDIRS < <(find /home -maxdepth 2 -type d -name Maildir | sed 's|^/||')
log "${#MAILDIRS[@]} boite(s) Maildir trouvee(s)"

tar -czpf "$ARCHIVE" -C / --ignore-failed-read etc "${MAILDIRS[@]}" 2>/dev/null
rc=$?
# rc=1 : un fichier a change pendant la lecture (normal sur un serveur mail actif)
if (( rc > 1 )); then
  log "ERREUR tar (code $rc)"; rm -f "$ARCHIVE"; exit 1
fi

# Verification d'integrite + empreinte
if tar -tzf "$ARCHIVE" >/dev/null 2>&1; then
  sha256sum "$ARCHIVE" > "$ARCHIVE.sha256"
  log "Archive OK : $(du -h "$ARCHIVE" | cut -f1)"
else
  log "ERREUR : archive corrompue"; exit 1
fi

# Rotation
old=$(find "$BACKUP_DIR" -name 'mail-backup_*' -mtime +"$RETENTION_DAYS" | wc -l)
find "$BACKUP_DIR" -name 'mail-backup_*' -mtime +"$RETENTION_DAYS" -delete
log "Rotation : $old ancien(s) fichier(s) supprime(s) (> ${RETENTION_DAYS} j)"
log "Sauvegarde terminee"
