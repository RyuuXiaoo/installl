#!/usr/bin/env bash
set -Eeuo pipefail
THEME_ID="xspedia-comic"
THEME_VERSION="1.0.6"
REPO_RAW="${XSPEDIA_RAW_BASE:-https://raw.githubusercontent.com/RyuuXiaoo/installl/refs/heads/main}"
PANEL_DIR="${1:-${PANEL_DIR:-/var/www/pterodactyl}}"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
spin(){ 
 local pid="$1" label="$2" frames='|/-\\' i=0
 while kill -0 "$pid" 2>/dev/null; do
   printf "\r\\033[1;36m[XS-COMIC][0m %s %s" "$label" "${frames:i++%4:1}"
   sleep 0.12
 done
}
run_step(){
 local label="$1"; shift
 "$@" >"$TMP_DIR/step.log" 2>&1 &
 local pid=$!
 spin "$pid" "$label"
 local status=0
 wait "$pid" || status=$?
 printf "\r\\033[1;32m[XS-COMIC] ✓\\033[0m %s                         \\n" "$label"
 if [[ "$status" -ne 0 ]]; then cat "$TMP_DIR/step.log" >&2; return "$status"; fi
}
log(){ printf '\033[1;32m[XS-COMIC]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[XS-COMIC ERROR]\033[0m %s\n' "$*" >&2; exit 1; }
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
CSS_LINK='<link rel="stylesheet" href="/themes/xspedia-comic/theme.css?v=1.0.6">'
[[ -f "$ADMIN_LAYOUT" ]] || die "Layout admin tidak ditemukan: $ADMIN_LAYOUT"
[[ -f "$CLIENT_LAYOUT" ]] || die "Layout client tidak ditemukan: $CLIENT_LAYOUT"
grep -qi '</head>' "$ADMIN_LAYOUT" || die "Tag </head> admin tidak ditemukan."
grep -qi '</head>' "$CLIENT_LAYOUT" || die "Tag </head> client tidak ditemukan."
grep -q 'skin-blue' "$ADMIN_LAYOUT" || die "Struktur admin tidak cocok dengan Pterodactyl 1.x."
grep -Fq "\$asset->js('main.js')" "$CLIENT_LAYOUT" || die "Struktur client tidak cocok dengan Pterodactyl 1.x."
log "Mengunduh CSS dari GitHub..."
CSS_URL="$REPO_RAW/theme/theme.css"
curl -fLsS --retry 2 --connect-timeout 15 "$CSS_URL" -o "$TMP_DIR/theme.css" || die "Gagal mengunduh $CSS_URL. Pastikan repository public dan file ada di theme/theme.css."
[[ -s "$TMP_DIR/theme.css" ]] || die "File CSS kosong."
mkdir -p "$BACKUP_DIR" "$THEME_DIR"
[[ -f "$BACKUP_DIR/admin.blade.php.original" ]] || cp -p "$ADMIN_LAYOUT" "$BACKUP_DIR/admin.blade.php.original"
[[ -f "$BACKUP_DIR/wrapper.blade.php.original" ]] || cp -p "$CLIENT_LAYOUT" "$BACKUP_DIR/wrapper.blade.php.original"
inject_link(){
 local file="$1" tmp
 if grep -Fq "$MARK_START" "$file"; then
   sed -i "/$MARK_START/,/$MARK_END/{s#<link rel=\"stylesheet\" href=\"[^\"]*\">#$CSS_LINK#;}" "$file"
   return
 fi
 tmp="$(mktemp "${file}.xsc.XXXXXX")"
 awk -v start="$MARK_START" -v end="$MARK_END" -v link="$CSS_LINK" 'BEGIN{done=0} {if(!done && tolower($0) ~ /<\/head>/){print "        " start; print "        " link; print "        " end; done=1} print} END{if(!done) exit 42}' "$file" > "$tmp" || { rm -f "$tmp"; die "Gagal menyisipkan link CSS pada $file"; }
 cat "$tmp" > "$file"; rm -f "$tmp"
}
run_step "Menyiapkan folder tema dan backup" mkdir -p "$BACKUP_DIR" "$THEME_DIR"\ncp "$TMP_DIR/theme.css" "$THEME_DEST"
chmod 0644 "$THEME_DEST"
inject_link "$ADMIN_LAYOUT"
inject_link "$CLIENT_LAYOUT"
(cd "$PANEL_DIR" && php artisan view:clear) || log "Peringatan: jalankan php artisan view:clear secara manual."
log "Tema berhasil dipasang. CSS: $THEME_DEST"\nlog "Semua proses instalasi selesai 100%."
log "Backup awal: $BACKUP_DIR"
log "Refresh browser / hapus cache browser."
