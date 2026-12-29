# Read by Plasma at login. If the monitor hangs on the NVIDIA port, the desktop is drawn by the
# NVIDIA card too, so that pictures are not copied from Intel to NVIDIA. On the Intel port
# nothing is set. If a login with NVIDIA did not live for a minute, the next one uses Intel.
sunset_gpu() {
    sys=${SUNSET_SYS:-/sys/class/drm} try="$HOME/.local/state/sunset-gpu-try"
    nv= other= ext=
    for c in "$sys"/card[0-9]; do
        case $(cat "$c/device/vendor" 2>/dev/null) in
            0x10de) nv=${c##*/} ;;
            0x8086) other=${c##*/} ;;
        esac
    done
    [ -n "$nv" ] && [ -n "$other" ] || return 0
    for s in "$sys/$nv"-*/status; do [ "$(cat "$s" 2>/dev/null)" = connected ] && ext=1; done
    [ -n "$ext" ] || return 0
    if [ -e "$try" ]; then rm -f "$try"; return 0; fi
    mkdir -p "${try%/*}" && : > "$try" || return 0
    export KWIN_DRM_DEVICES="/dev/dri/$nv:/dev/dri/$other"
    setsid sh -c 'sleep 60; pgrep -u "$(id -u)" -x kwin_wayland && pgrep -u "$(id -u)" -x plasmashell && rm -f "$0"' "$try" >/dev/null 2>&1 </dev/null &
}
sunset_gpu
unset -f sunset_gpu
