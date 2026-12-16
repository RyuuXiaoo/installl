#!/usr/bin/env bash
set -Eeuo pipefail

THEME_ID="xspedia-comic"
THEME_VERSION="1.0.0"
MARK_START='<!-- XSPEDIA-COMIC-THEME:START -->'
MARK_END='<!-- XSPEDIA-COMIC-THEME:END -->'
CSS_LINK='<link rel="stylesheet" href="/themes/xspedia-comic/theme.css?v=1.0.0">'

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd -P)" || SCRIPT_DIR=""
RAW_BASE="https://raw.githubusercontent.com/RyuuXiaoo/installl/refs/heads/main"
PANEL_DIR="${1:-${PANEL_DIR:-/var/www/pterodactyl}}"

log()  { printf '\033[1;32m[XS-COMIC]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[XS-COMIC]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[XS-COMIC ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

[[ "$(id -u)" -eq 0 ]] || die "Jalankan dengan sudo/root: sudo bash install.sh /var/www/pterodactyl"
[[ -d "$PANEL_DIR" ]] || die "Folder panel tidak ditemukan: $PANEL_DIR"
PANEL_DIR="$(cd -- "$PANEL_DIR" && pwd -P)"

ADMIN_LAYOUT="$PANEL_DIR/resources/views/layouts/admin.blade.php"
CLIENT_LAYOUT="$PANEL_DIR/resources/views/templates/wrapper.blade.php"
THEME_SOURCE="${SCRIPT_DIR:+$SCRIPT_DIR/theme/theme.css}"
REMOTE_THEME=""
THEME_DEST="$PANEL_DIR/public/themes/$THEME_ID/theme.css"
BACKUP_DIR="$PANEL_DIR/storage/app/$THEME_ID-backup"

[[ -f "$PANEL_DIR/artisan" && -f "$PANEL_DIR/composer.json" ]] || die "Folder ini tidak terlihat seperti instalasi Laravel/Pterodactyl yang lengkap."
if [[ -z "$THEME_SOURCE" || ! -f "$THEME_SOURCE" ]]; then
    command -v curl >/dev/null 2>&1 || die "curl tidak ditemukan. Install curl terlebih dahulu."
    REMOTE_THEME="$(mktemp)"
    if ! curl -fLsS --retry 3 --connect-timeout 15 "$RAW_BASE/theme/theme.css" -o "$REMOTE_THEME"; then
        rm -f "$REMOTE_THEME"
        die "Gagal mengunduh theme.css dari GitHub. Pastikan file tersedia di repository RyuuXiaoo/install pada folder theme/."
    fi
    THEME_SOURCE="$REMOTE_THEME"
fi
trap '[[ -z "${REMOTE_THEME:-}" ]] || rm -f "$REMOTE_THEME"' EXIT
[[ -f "$ADMIN_LAYOUT" ]] || die "Layout admin 1.x tidak ditemukan: $ADMIN_LAYOUT"
[[ -f "$CLIENT_LAYOUT" ]] || die "Layout client React tidak ditemukan: $CLIENT_LAYOUT"

# Guard against installing on an incompatible layout or Pterodactyl 2.x.
grep -q 'skin-blue' "$ADMIN_LAYOUT" || die "Struktur AdminLTE Pterodactyl 1.x tidak cocok. Instalasi dibatalkan tanpa perubahan."
grep -Fq "\$asset->js('main.js')" "$CLIENT_LAYOUT" || die "Layout React Pterodactyl 1.x tidak cocok. Instalasi dibatalkan tanpa perubahan."
grep -qi '</head>' "$ADMIN_LAYOUT" || die "Tag </head> tidak ditemukan pada layout admin."
grep -qi '</head>' "$CLIENT_LAYOUT" || die "Tag </head> tidak ditemukan pada layout client."

mkdir -p "$BACKUP_DIR" "$PANEL_DIR/public/themes/$THEME_ID"

# Keep the first pristine copy. Re-running the installer never overwrites it.
if [[ ! -f "$BACKUP_DIR/admin.blade.php.original" ]]; then
    cp -p "$ADMIN_LAYOUT" "$BACKUP_DIR/admin.blade.php.original"
fi
if [[ ! -f "$BACKUP_DIR/wrapper.blade.php.original" ]]; then
    cp -p "$CLIENT_LAYOUT" "$BACKUP_DIR/wrapper.blade.php.original"
fi

inject_theme_link() {
    local file="$1"
    local tmp
    if grep -Fq "$MARK_START" "$file"; then
        log "Link theme sudah ada: ${file#$PANEL_DIR/}"
        return 0
    fi
    tmp="$(mktemp "${file}.xsc.XXXXXX")"
    if ! awk -v start="$MARK_START" -v end="$MARK_END" -v link="$CSS_LINK" '
        BEGIN { inserted = 0 }
        {
            if (!inserted && tolower($0) ~ /<\/head>/) {
                print "        " start
                print "        " link
                print "        " end
                inserted = 1
            }
            print
        }
        END { if (!inserted) exit 42 }
    ' "$file" > "$tmp"; then
        rm -f "$tmp"
        die "Gagal memasang link CSS pada $file. File asli tidak diubah."
    fi
    cat "$tmp" > "$file"
    rm -f "$tmp"
}

cp "$THEME_SOURCE" "$THEME_DEST"
chmod 0644 "$THEME_DEST"
chmod 0755 "$PANEL_DIR/public/themes/$THEME_ID"
inject_theme_link "$ADMIN_LAYOUT"
inject_theme_link "$CLIENT_LAYOUT"

if command -v php >/dev/null 2>&1; then
    (cd "$PANEL_DIR" && php artisan view:clear >/dev/null) || warn "Cache Blade gagal dibersihkan otomatis. Jalankan: php artisan view:clear"
else
    warn "PHP CLI tidak ditemukan; jalankan php artisan view:clear secara manual."
fi

log "Tema $THEME_ID v$THEME_VERSION berhasil dipasang."
log "Folder panel : $PANEL_DIR"
log "Backup awal  : $BACKUP_DIR"
log "Hard refresh browser untuk memuat CSS terbaru (Ctrl+F5)."
log "Untuk menghapus tema: sudo bash uninstall.sh $PANEL_DIR"
