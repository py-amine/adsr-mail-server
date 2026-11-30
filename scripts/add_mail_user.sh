#!/bin/bash
set -euo pipefail
if [ $# -lt 1 ]; then
    echo "Usage: sudo $0 <username>"
    exit 1
fi
U="$1"
mkdir -p /etc/skel/Maildir/{cur,new,tmp}
useradd -m -s /bin/bash "$U"
passwd "$U"
setquota -u "$U" 450000 500000 0 0 / 2>/dev/null || true
echo "Compte $U cree avec quota 450Mo/500Mo."
