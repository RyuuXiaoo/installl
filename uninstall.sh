#!/usr/bin/env bash
set -Eeuo pipefail

THEME_ID="xspedia-comic"
MARK_START='<!-- XSPEDIA-COMIC-THEME:START -->'
MARK_END='<!-- XSPEDIA-COMIC-THEME:END -->'
PANEL_DIR="${1:-${PANEL_DIR:-/var/www/pterodactyl}}"

log()  { printf '\033[1;32m[XS-COMIC]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[XS-COMIC]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[XS-COMIC ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

[[ "$(id -u)" -eq 0 ]] || die "Jalankan dengan sudo/root: sudo bash uninstall.sh /var/www/pterodactyl"
[[ -d "$PANEL_DIR" ]] || die "Folder panel tidak ditemukan: $PANEL_DIR"
PANEL_DIR="$(cd -- "$PANEL_DIR" && pwd -P)"

remove_theme_block() {
    local file="$1"
    local tmp
    [[ -f "$file" ]] || { warn "Lewati file yang tidak ada: $file"; return 0; }
    grep -Fq "$MARK_START" "$file" || { log "Tidak ada penanda tema pada ${file#$PANEL_DIR/}"; return 0; }
    tmp="$(mktemp "${file}.xsc.XXXXXX")"
    if ! awk -v start="$MARK_START" -v end="$MARK_END" '
        index($0, start) { skipping = 1; found = 1; next }
        skipping && index($0, end) { skipping = 0; next }
        !skipping { print }
        END { if (skipping || !found) exit 43 }
    ' "$file" > "$tmp"; then
        rm -f "$tmp"
        die "Penanda tema tidak lengkap pada $file. Tidak mengubah file tersebut."
    fi
    cat "$tmp" > "$file"
    rm -f "$tmp"
    log "Link tema dihapus dari ${file#$PANEL_DIR/}"
}

remove_theme_block "$PANEL_DIR/resources/views/layouts/admin.blade.php"
remove_theme_block "$PANEL_DIR/resources/views/templates/wrapper.blade.php"
rm -rf "$PANEL_DIR/public/themes/$THEME_ID"

if command -v php >/dev/null 2>&1 && [[ -f "$PANEL_DIR/artisan" ]]; then
    (cd "$PANEL_DIR" && php artisan view:clear >/dev/null) || warn "Cache Blade gagal dibersihkan otomatis. Jalankan: php artisan view:clear"
fi

log "Tema $THEME_ID telah dihapus."
log "Backup asli tetap disimpan di storage/app/$THEME_ID-backup untuk pemulihan manual bila diperlukan."
