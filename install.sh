#!/usr/bin/env bash
set -Eeuo pipefail

THEME_ID="xspedia-comic"
THEME_VERSION="1.0.7"
REPO_RAW="${XSPEDIA_RAW_BASE:-https://raw.githubusercontent.com/RyuuXiaoo/installl/refs/heads/main}"
PANEL_DIR="${1:-${PANEL_DIR:-/var/www/pterodactyl}}"

log(){ printf '\033[1;32m[XS-COMIC]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[XS-COMIC WARNING]\033[0m %s\n' "$*" >&2; }
die(){ printf '\033[1;31m[XS-COMIC ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

# Create a private working directory. Some hosts have no writable /tmp,
# so try TMPDIR, /tmp, then /var/tmp.
TMP_DIR=""
for base in "${TMPDIR:-}" /tmp /var/tmp; do
    [[ -n "$base" ]] || continue
    if mkdir -p "$base" 2>/dev/null; then
        TMP_DIR="$(mktemp -d "$base/xspedia-comic.XXXXXX" 2>/dev/null || true)"
        [[ -n "$TMP_DIR" ]] && break
    fi
done
[[ -n "$TMP_DIR" && -d "$TMP_DIR" ]] || die "Tidak bisa membuat direktori sementara. Periksa izin TMPDIR, /tmp, dan /var/tmp."
trap 'rm -rf -- "$TMP_DIR"' EXIT

spin(){
    local pid="$1" label="$2" frames='|/-\\' i=0
    while kill -0 "$pid" 2>/dev/null; do
        printf '\r\033[1;36m[XS-COMIC]\033[0m %s %s' "$label" "${frames:i%4:1}"
        i=$((i + 1))
        sleep 0.12
    done
}
run_step(){
    local label="$1"
    shift
    "$@" >"$TMP_DIR/step.log" 2>&1 &
    local pid=$!
    spin "$pid" "$label"
    local status=0
    wait "$pid" || status=$?
    if [[ "$status" -eq 0 ]]; then
        printf '\r\033[1;32m[XS-COMIC] ✓\033[0m %s                         \n' "$label"
    else
        printf '\r\033[1;31m[XS-COMIC] ✗\033[0m %s                         \n' "$label" >&2
        cat "$TMP_DIR/step.log" >&2
        return "$status"
    fi
}

[[ "$(id -u)" -eq 0 ]] || die "Jalankan sebagai root: sudo -i"
[[ -d "$PANEL_DIR" ]] || die "Folder panel tidak ditemukan: $PANEL_DIR"
PANEL_DIR="$(cd "$PANEL_DIR" && pwd -P)"
[[ -f "$PANEL_DIR/artisan" && -f "$PANEL_DIR/composer.json" ]] || die "Folder bukan instalasi Pterodactyl/Laravel lengkap."

ADMIN_LAYOUT="$PANEL_DIR/resources/views/layouts/admin.blade.php"
CLIENT_LAYOUT="$PANEL_DIR/resources/views/templates/wrapper.blade.php"
THEME_DIR="$PANEL_DIR/public/themes/$THEME_ID"
BACKUP_DIR="$PANEL_DIR/storage/app/$THEME_ID-backup"
THEME_DEST="$THEME_DIR/theme.css"
MARK_START='<!-- XSPEDIA-COMIC-THEME:START -->'
MARK_END='<!-- XSPEDIA-COMIC-THEME:END -->'
CSS_LINK='<link rel="stylesheet" href="/themes/xspedia-comic/theme.css?v=1.0.7">'

[[ -f "$ADMIN_LAYOUT" ]] || die "Layout admin tidak ditemukan: $ADMIN_LAYOUT"
[[ -f "$CLIENT_LAYOUT" ]] || die "Layout client tidak ditemukan: $CLIENT_LAYOUT"
grep -qi '</head>' "$ADMIN_LAYOUT" || die "Tag </head> admin tidak ditemukan."
grep -qi '</head>' "$CLIENT_LAYOUT" || die "Tag </head> client tidak ditemukan."
grep -q 'skin-blue' "$ADMIN_LAYOUT" || die "Struktur admin tidak cocok dengan Pterodactyl 1.x."
grep -Fq "\$asset->js('main.js')" "$CLIENT_LAYOUT" || die "Struktur client tidak cocok dengan Pterodactyl 1.x."

printf '\033[1;36m╔══════════════════════════════════════╗\n║       XS-PEDIA COMIC THEME v%s       ║\n╚══════════════════════════════════════╝\033[0m\n' "$THEME_VERSION"
log "Pemeriksaan selesai. Memulai instalasi..."

CSS_URL="$REPO_RAW/theme/theme.css"
run_step "Mengunduh stylesheet dari GitHub" \
    curl -fLsS --retry 2 --connect-timeout 15 "$CSS_URL" -o "$TMP_DIR/theme.css" \
    || die "Gagal mengunduh $CSS_URL. Pastikan repository public dan file ada di theme/theme.css."
[[ -s "$TMP_DIR/theme.css" ]] || die "File CSS kosong."

run_step "Membuat folder tema dan backup" mkdir -p "$BACKUP_DIR" "$THEME_DIR" \
    || die "Gagal membuat folder tema/backup. Periksa izin folder panel."
[[ -f "$BACKUP_DIR/admin.blade.php.original" ]] || cp -p "$ADMIN_LAYOUT" "$BACKUP_DIR/admin.blade.php.original"
[[ -f "$BACKUP_DIR/wrapper.blade.php.original" ]] || cp -p "$CLIENT_LAYOUT" "$BACKUP_DIR/wrapper.blade.php.original"

inject_link(){
    local file="$1" tmp
    if grep -Fq "$MARK_START" "$file"; then
        sed -i "/$MARK_START/,/$MARK_END/{s#<link rel=\"stylesheet\" href=\"[^\"]*\">#$CSS_LINK#;}" "$file"
        return
    fi
    tmp="$(mktemp "${file}.xsc.XXXXXX")" || die "Tidak bisa membuat file sementara di $(dirname "$file")."
    awk -v start="$MARK_START" -v end="$MARK_END" -v link="$CSS_LINK" '
        BEGIN{done=0}
        {if(!done && tolower($0) ~ /<\/head>/){print "        " start; print "        " link; print "        " end; done=1} print}
        END{if(!done) exit 42}
    ' "$file" > "$tmp" || { rm -f "$tmp"; die "Gagal menyisipkan link CSS pada $file"; }
    cat "$tmp" > "$file"
    rm -f "$tmp"
}

run_step "Menyalin file CSS tema" cp "$TMP_DIR/theme.css" "$THEME_DEST" \
    || die "Gagal menyalin CSS ke $THEME_DEST."
chmod 0644 "$THEME_DEST"

run_step "Memasang CSS pada halaman Admin" inject_link "$ADMIN_LAYOUT" \
    || die "Gagal memasang CSS Admin."
run_step "Memasang CSS pada dashboard Server" inject_link "$CLIENT_LAYOUT" \
    || die "Gagal memasang CSS dashboard."
run_step "Membersihkan cache tampilan Laravel" bash -c 'cd "$1" && php artisan view:clear' _ "$PANEL_DIR" \
    || warn "Cache tidak berhasil dibersihkan. Jalankan php artisan view:clear secara manual."

log "Tema berhasil dipasang. CSS: $THEME_DEST"
log "Backup awal: $BACKUP_DIR"
log "Semua proses instalasi selesai 100%."
log "Refresh browser / hapus cache browser."
