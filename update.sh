#!/usr/bin/env bash
# Take the changes made on this desktop into the repository. Nothing is uploaded.
set -u
cd "$(dirname "$(readlink -f "$0")")" || exit 1
python3 tools/collect.py || { echo "Yukarıdaki satırlar temizlenmeden GitHub'a yükleme."; exit 1; }
[ -d .git ] && git status --short
echo "Paket güncel. Yüklemek için: git add -A && git commit -m 'Güncelleme' && git push"
