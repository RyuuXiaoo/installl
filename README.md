# XS-Pedia Comic Theme for Pterodactyl

Tema bergaya komik untuk **Pterodactyl Panel 1.15.3**. Desain mengikuti referensi: panel gelap biru-abu, aksen hijau terang, kartu tebal seperti panel komik, outline gelap, dan bayangan keras. CSS mencakup area **admin klasik (AdminLTE)** dan **client React**.

> Tema ini hanya mengubah tampilan. Tidak mengubah database, API, login, permission, file server, Wings, atau fitur order. Tidak membutuhkan Blueprint, Node.js, Yarn, Composer install, maupun build frontend.

## Isi paket

```text
xspedia-comic-theme/
├── install.sh
├── uninstall.sh
├── README.md
├── LICENSE
├── .gitignore
├── theme/
│   ├── theme.css
│   └── theme.json
└── docs/
    └── COMPATIBILITY.md
```

## Persyaratan

- Pterodactyl Panel **1.15.3** (target utama).
- Akses SSH dan hak `root`/`sudo` ke server panel.
- Folder instalasi standar `/var/www/pterodactyl`, atau path custom.
- `bash`, `awk`, `grep`, dan PHP CLI.

Installer memeriksa penanda struktur layout AdminLTE + React dari Pterodactyl 1.x. Jika layout tidak cocok, proses dihentikan sebelum perubahan dilakukan. Jangan dipaksakan pada Pterodactyl 2.x.

## Instalasi

### Cara A — dari file ZIP

1. Upload ZIP ke server panel, lalu ekstrak.
2. Masuk ke folder hasil ekstrak.
3. Jalankan:

```bash
cd xspedia-comic-theme
sudo bash install.sh /var/www/pterodactyl
```

Jika panel berada di lokasi lain, ganti argumen path-nya, misalnya:

```bash
sudo bash install.sh /home/panel/pterodactyl
```

### Cara B — JuiceSSH melalui GitHub Raw

Repository yang digunakan adalah `RyuuXiaoo/installl` (tiga huruf `l` di akhir). Pastikan repository **public** dan susunan file di branch `main` adalah `install.sh`, `uninstall.sh`, dan `theme/theme.css`. Jalankan sebagai root:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/RyuuXiaoo/installl/refs/heads/main/install.sh)
```

Installer mengunduh CSS dari:

```text
https://raw.githubusercontent.com/RyuuXiaoo/installl/refs/heads/main/theme/theme.css
```

Untuk panel di lokasi selain `/var/www/pterodactyl`, berikan path sebagai argumen setelah URL dengan cara mengunduh skrip terlebih dahulu, atau atur `PANEL_DIR` sebelum menjalankannya.

## Setelah instalasi

- Buka kembali panel.
- Lakukan hard refresh browser (`Ctrl + F5` di desktop). Di ponsel, tutup tab panel lalu buka ulang atau bersihkan cache situs.
- Jika CSS belum berubah, jalankan `cd /var/www/pterodactyl && php artisan view:clear`, kemudian refresh lagi.

## Menghapus tema

Dari folder repository:

```bash
sudo bash uninstall.sh /var/www/pterodactyl
```

Skrip hanya menghapus blok link CSS yang ditambahkan dan file tema. Ia tidak menimpa ulang seluruh Blade layout dengan backup lama, sehingga perubahan panel lain yang dibuat setelah instalasi tidak ikut tertimpa. Salinan file asli disimpan di:

```text
storage/app/xspedia-comic-backup/
```

## Catatan update panel

Pembaruan Pterodactyl dapat mengganti file layout dan menghapus link CSS tema. Setelah update, jalankan ulang `install.sh` dari folder repository yang sama. Jika struktur layout berubah, installer akan berhenti dan meminta penyesuaian; jangan mengabaikan pemeriksaan tersebut.

## Kustomisasi

Warna utama berada di bagian `:root` pada `theme/theme.css`. Variabel yang umum diubah:

- `--xsc-bg`: latar belakang.
- `--xsc-panel`: warna kartu.
- `--xsc-green`: aksen hijau.
- `--xsc-yellow`: aksen kuning.
- `--xsc-blue`: aksen biru.

## Batas kompatibilitas

Paket ini ditujukan untuk susunan file Pterodactyl **1.15.3** yang memiliki `resources/views/layouts/admin.blade.php` (AdminLTE) dan `resources/views/templates/wrapper.blade.php` (React client). CSS dapat memerlukan penyetelan lagi pada fork panel, tema pihak ketiga, atau versi yang sudah mengubah markup. Paket belum diuji pada server produksi pengguna karena tidak ada akses ke server tersebut.
