#!/usr/bin/env bash
# Bring back the desktop as it was before install.sh. Installed packages stay.
set -u
cd "$(dirname "$(readlink -f "$0")")" || exit 1
if [ "${1:-}" = --home ]; then exec python3 tools/setup.py uninstall --home "${2:?}"; fi
[ "$(id -u)" -ne 0 ] || { echo "Bunu root olarak değil, kendi kullanıcınla çalıştır."; exit 1; }
state=$HOME/.local/state/iaido
[ -e "$state/files.json" ] || { echo "Geri alınacak bir kurulum bulunamadı."; exit 1; }
read -rp "Masaüstü, Iaido'dan önceki hâline dönsün mü? Sonradan yaptığın panel ve renk ayarları da gider. [e/H] " a
[[ $a =~ ^[Ee] ]] || exit 0
[ -x ~/.local/bin/sunset-gamemode ] && ~/.local/bin/sunset-gamemode off
if [ -e "$state/boot" ]; then
    old=$(cat "$state/boot"); rebuild=(mkinitcpio -P); command -v limine-mkinitcpio >/dev/null && rebuild=(limine-mkinitcpio)
    sudo plymouth-set-default-theme "$old" && sudo "${rebuild[@]}" && sudo rm -r /usr/share/plymouth/themes/iaido
fi
if [ -e "$state/login" ]; then
    old=$(cat "$state/login")
    sudo rm -f /etc/sddm.conf.d/zzz-iaido.conf; sudo rm -r /usr/share/sddm/themes/iaido
    case $old in none|sddm.service) ;; *) sudo systemctl enable --force "$old" ;; esac
fi
systemctl --user stop plasma-plasmashell.service sunset-wave.service
python3 tools/setup.py uninstall
systemctl --user daemon-reload
qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1
systemctl --user start plasma-plasmashell.service
echo "Bitti. Bilgisayarı yeniden başlat."
