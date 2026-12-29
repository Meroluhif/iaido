#!/usr/bin/env bash
# Iaido: a red samurai desktop for KDE Plasma with a one-click game mode.
set -u
cd "$(dirname "$(readlink -f "$0")")" || exit 1

usage() { cat <<'X'
Kullanım: ./install.sh [seçenekler]
  --yes           soru sorma, hepsini kur
  --no-packages   paket kurma
  --no-login      oturum açma ekranına dokunma
  --no-boot       açılış ekranına dokunma
  --home KLASÖR   yalnızca dosyaları verilen klasöre kur (deneme için)
X
}
YES=; PACKAGES=1; LOGIN=1; BOOT=1; TARGET=
while [ $# -gt 0 ]; do case $1 in
    --yes) YES=1 ;; --no-packages) PACKAGES= ;; --no-login) LOGIN= ;; --no-boot) BOOT= ;;
    --home) TARGET=${2:?--home bir klasör ister}; shift ;; -h|--help) usage; exit ;; *) usage; exit 2 ;;
esac; shift; done

say()  { printf '\n\033[1;31m▌\033[0m \033[1m%s\033[0m\n' "$*"; }
warn() { printf '\033[33m! %s\033[0m\n' "$*"; WARNED+=("$*"); }
ask()  { [ -n "$YES" ] && return 0; local a; read -rp "  $1 [E/h] " a; [[ ! $a =~ ^[HhNn] ]]; }
WARNED=()

if [ -n "$TARGET" ]; then mkdir -p "$TARGET" && exec python3 tools/setup.py install --home "$TARGET"; fi

[ "$(id -u)" -ne 0 ] || { echo "Bunu root olarak değil, kendi kullanıcınla çalıştır (sudo yazma)."; exit 1; }
command -v pacman >/dev/null || { echo "Bu betik CachyOS / Arch Linux için."; exit 1; }
command -v plasmashell >/dev/null || { echo "KDE Plasma kurulu değil. Önce CachyOS'u KDE seçeneğiyle kur."; exit 1; }
version=$(LC_ALL=C plasmashell --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+' | head -1)
[ "$version" = 6.8 ] || warn "Plasma $version kullanıyorsun. Iaido 6.8 ile denendi, bazı parçalar farklı görünebilir."

if [ -n "$PACKAGES" ]; then
    say "Gerekli paketler (şifre sorulur)"
    packages=(python python-websockets cava qt6-tools kde-cli-tools plasma-workspace plasma-nm plasma-pa bluedevil milou kirigami-addons
        layer-shell-qt power-profiles-daemon lm_sensors gamemode spectacle konsole fish starship fastfetch
        tela-circle-icon-theme-standard papirus-icon-theme ocean-sound-theme breeze-gtk
        inter-font ttf-jetbrains-mono-nerd ttf-nerd-fonts-symbols kwin-effect-rounded-corners)
    ready=()
    for p in "${packages[@]}"; do
        if pacman -Qq "$p" >/dev/null 2>&1 || pacman -Sp "$p" >/dev/null 2>&1; then ready+=("$p"); else warn "Paket depoda bulunamadı: $p"; fi
    done
    sudo pacman -S --needed --noconfirm "${ready[@]}" || { echo "Paketler kurulamadı. Önce 'sudo pacman -Syu' ile sistemi güncelle, yeniden başlat ve tekrar dene."; exit 1; }
    if ! pacman -Qq darkly-bin >/dev/null 2>&1 && ! pacman -Qq darkly >/dev/null 2>&1; then
        aur=$(command -v paru || command -v yay || true)
        if [ -z "$aur" ]; then warn "paru ya da yay yok: pencere teması Darkly kurulamadı (AUR: darkly-bin)."
        elif ask "Pencere teması Darkly AUR'dan kurulsun mu?"; then "$aur" -S --needed --noconfirm darkly-bin || warn "Darkly kurulamadı, pencereler varsayılan temayla görünür."
        fi
    fi
fi

say "Masaüstü"
live=; [ "${XDG_CURRENT_DESKTOP:-}" = KDE ] && systemctl --user is-active --quiet plasma-plasmashell.service && live=1
[ -n "$live" ] && systemctl --user stop plasma-plasmashell.service
python3 tools/setup.py install; done=$?
if [ -n "$live" ]; then
    if [ $done = 0 ]; then
        # KWin keeps the shortcuts in memory: tell it directly, too (Search and Alt+F2)
        gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel --method org.kde.KGlobalAccel.setForeignShortcut \
            "['org.kde.krunner.desktop','_launch','KRunner','KRunner']" "[16777362, 150994993]" >/dev/null 2>&1
        systemctl --user daemon-reload
        systemctl --user start sunset-wave.service
        plasma-apply-colorscheme Sunset1A >/dev/null 2>&1
        qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1
    fi
    systemctl --user start plasma-plasmashell.service
fi
[ $done = 0 ] || { echo "Dosyalar kurulamadı. Geri almak için: ./uninstall.sh"; exit 1; }

state=$HOME/.local/state/iaido
if [ -n "$LOGIN" ] && ask "Oturum açma ekranı da değişsin mi? (SDDM kullanılır, şifre sorulur)"; then
    say "Oturum açma ekranı"
    if sudo pacman -S --needed --noconfirm sddm; then
        old=$(basename "$(readlink /etc/systemd/system/display-manager.service 2>/dev/null)" 2>/dev/null)
        [ -e "$state/login" ] || printf '%s\n' "${old:-none}" > "$state/login"
        t=/usr/share/sddm/themes/iaido
        sudo install -d "$t" /etc/sddm.conf.d && sudo install -m644 system/sddm/* art/wallpaper.jpg "$t/" &&
            sudo sed -i 's/^Name=.*/Name=Iaido/; s/^Theme-Id=.*/Theme-Id=iaido/' "$t/metadata.desktop" &&
            printf '[General]\nInputMethod=\n\n[Theme]\nCurrent=iaido\nCursorTheme=breeze_cursors\n' | sudo tee /etc/sddm.conf.d/zzz-iaido.conf >/dev/null &&
            { [ "$old" = sddm.service ] || sudo systemctl enable --force sddm.service; } || warn "Oturum açma ekranı tamamlanamadı."
    else warn "SDDM kurulamadı."; fi
fi

if [ -n "$BOOT" ] && command -v plymouth-set-default-theme >/dev/null && ask "Açılış ekranı da değişsin mi? (birkaç dakika sürebilir)"; then
    say "Açılış ekranı"
    if grep -qE '^HOOKS=.*plymouth' /etc/mkinitcpio.conf /etc/mkinitcpio.conf.d/*.conf 2>/dev/null; then
        [ -e "$state/boot" ] || plymouth-set-default-theme > "$state/boot"
        t=/usr/share/plymouth/themes/iaido
        rebuild=(mkinitcpio -P); command -v limine-mkinitcpio >/dev/null && rebuild=(limine-mkinitcpio)
        sudo install -d "$t" && sudo install -m644 system/plymouth/*.png "$t/" &&
            sed 's/^Name=.*/Name=iaido/; s#themes/sunset#themes/iaido#' system/plymouth/sunset.plymouth | sudo tee "$t/iaido.plymouth" >/dev/null &&
            sudo plymouth-set-default-theme iaido && sudo "${rebuild[@]}" || warn "Açılış ekranı tamamlanamadı."
    else warn "Sistemin açılışı Plymouth kullanmıyor, açılış ekranı atlandı."; fi
fi

say "Bitti"
[ ${#WARNED[@]} -eq 0 ] || printf '  \033[33m! %s\033[0m\n' "${WARNED[@]}"
cat <<'X'
  1. Bilgisayarı yeniden başlat.
  2. Duvar kağıdını seç: masaüstüne sağ tık > Masaüstü ve Duvar Kağıdı.
  3. Hava durumuna sağ tık > Yapılandır: şehrini yaz.
  Oyun modu: sağ üstteki bildirim panelinde. Geri almak için: ./uninstall.sh
X
