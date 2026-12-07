# 🎨 Panduan Lengkap Import UI DDev Hub ke Figma

Dokumen ini berisi panduan praktis untuk menyalin (**copy-paste**) dan mengimpor seluruh tampilan antarmuka (**UI Screens**) aplikasi **DDev Hub** ke dalam **Figma** dengan ukuran presisi mobile (*390 x 844 px*), palet warna hex resmi, dan font *Plus Jakarta Sans*.

---

## 📁 Berkas Aset Figma yang Telah Disediakan

Semua berkas telah disimpan di direktori lokal laptop Anda:
📂 `C:\Users\Davin Darmawan\Desktop\utb-tracker-mobile\figma_assets\`

| No | Berkas | Deskripsi | Kegunaan |
|---|---|---|---|
| 1 | [ddev_hub_all_screens.html](file:///C:/Users/Davin%20Darmawan/Desktop/utb-tracker-mobile/figma_assets/ddev_hub_all_screens.html) | Master Canvas HTML 9 Layar Lengkap Mobile | Untuk di-import via plugin Figma `html.to.design` |
| 2 | `svg_screens/01_login_screen.svg` | Tampilan Login & Splash Screen | Drag & drop langsung ke Figma |
| 3 | `svg_screens/02_beranda_tasks.svg` | Tampilan Beranda & Monitoring Tugas | Drag & drop langsung ke Figma |
| 4 | `svg_screens/03_jadwal_kuliah.svg` | Tampilan Jadwal Kuliah Mingguan | Drag & drop langsung ke Figma |
| 5 | `svg_screens/04_materi_kuliah.svg` | Tampilan Tab Materi Dosen (53 Modul) | Drag & drop langsung ke Figma |
| 6 | `svg_screens/05_rekap_presensi.svg` | Tampilan Rekap Presensi & Matriks 16 Sesi | Drag & drop langsung ke Figma |
| 7 | `svg_screens/06_profil_mahasiswa.svg` | Tampilan Profil, Avatar 2MB & Edit Kelas | Drag & drop langsung ke Figma |
| 8 | [FIGMA_DESIGN_SYSTEM.md](file:///C:/Users/Davin%20Darmawan/Desktop/utb-tracker-mobile/figma_assets/FIGMA_DESIGN_SYSTEM.md) | Token Desain, Hex Warna, Font, Radius | Panduan style guide di Figma |

---

## ⚡ 3 Cara Termudah Menyalin ke Figma

### 🚀 Cara 1: Drag & Drop File SVG ke Canvas Figma (Paling Cepat, 0 Detik & Tanpa Plugin)
Metode ini adalah cara paling instan dan tidak memerlukan plugin apa pun:
1. Buka **Figma** (baik di browser `figma.com` maupun aplikasi Figma Desktop).
2. Buka lembar kerja (canvas) kosong di project Anda.
3. Buka Windows File Explorer dan masuk ke folder:
   `C:\Users\Davin Darmawan\Desktop\utb-tracker-mobile\figma_assets\svg_screens`
4. **Pilih semua file `.svg`** (atau salah satu yang Anda inginkan), lalu **tarik (*drag & drop*) langsung ke atas canvas Figma**.
5. Selesai! Figma akan langsung mengubahnya menjadi **Vector Frame** yang bisa Anda klik per elemen, diubah teksnya, diganti warnanya, atau diatur ulang tata letaknya.

---

### 🪄 Cara 2: Import via Plugin Gratis "html.to.design" (Hasil Pixel-Perfect 100% Auto-Layout)
Jika Anda ingin seluruh komponen memiliki **Figma Auto-Layout**, layer terstruktur rapi, dan font asli:
1. Buka file [ddev_hub_all_screens.html](file:///C:/Users/Davin%20Darmawan/Desktop/utb-tracker-mobile/figma_assets/ddev_hub_all_screens.html) di browser Google Chrome (cukup klik dua kali).
2. Di Figma, buka menu **Plugins** -> Cari **"html.to.design"** (atau buka [Link Plugin html.to.design](https://www.figma.com/community/plugin/1159128344797053619)).
3. Jalankan plugin, lalu pilih opsi:
   * **Import from URL / File**: Masukkan alamat file HTML lokal Anda atau drag file HTML ke plugin.
   * Atau gunakan extension Chrome *html.to.design* saat membuka file HTML tersebut.
4. Klik tombol **Import**.
5. Seluruh 9 layar (Login, Beranda, Jadwal, Materi, Presensi, IPK, Chat, Profil, dan Bottom Sheet) akan tersalin seketika ke dalam Figma sebagai Frame native lengkap dengan Auto-Layout!

---

### 📋 Cara 3: Copy-Paste Kode SVG (Ctrl + C lalu Ctrl + V)
1. Buka salah satu file `.svg` menggunakan text editor (Notepad atau VS Code).
2. Tekan `Ctrl + A` (pilih semua) lalu `Ctrl + C` (salin).
3. Buka canvas Figma Anda, lalu tekan `Ctrl + V` (tempel).
4. Layar aplikasi langsung muncul di posisi kursor Anda dalam bentuk vector frame!

---

## 🎨 Palet Warna & Token Desain Resmi DDev Hub

Gunakan kode Hex berikut saat membuat style di Figma:

| Kategori | Hex Code | Nama Warna | Digunakan Untuk |
|---|---|---|---|
| **Primary** | `#4F46E5` | Indigo 600 | Tombol utama, tab aktif, icon header, branding |
| **Primary Gradient** | `#4F46E5` → `#2563EB` | Indigo to Blue | Hero banner beranda, avatar gradient |
| **Secondary (Success)** | `#10B981` / `#059669` | Emerald 600 | Presensi hadir, status tepat waktu, IPK Cumlaude |
| **Accent (Warning)** | `#F59E0B` / `#D97706` | Amber 600 | Badge sisa waktu, ruangan offline |
| **Danger** | `#EF4444` / `#DC2626` | Rose / Red 600 | Tugas lewat batas, presensi alpa, badge PDF |
| **Teal (Materi)** | `#0D9488` / `#14B8A6` | Teal 600 | Tab Materi Kuliah, folder modul dosen |
| **Background** | `#F8FAFC` | Slate 50 | Background kanvas seluruh halaman |
| **Surface Card** | `#FFFFFF` | Pure White | Kartu tugas, kartu jadwal, kartu profil |
| **Border Line** | `#E2E8F0` | Slate 200 | Border kartu, pembatas list, garis separator |
| **Text Primary** | `#0F172A` | Slate 900 | Judul utama, nama matkul, angka IPK |
| **Text Secondary** | `#64748B` | Slate 500 | Nama dosen, tanggal, caption subtitle |

### 🔤 Tipografi (Typography)
* **Font Family**: `Plus Jakarta Sans` (Tersedia gratis di Google Fonts & Figma).
* **Ukuran Frame**: `390 px` x `844 px` (Corner Radius: `40 px`).
* **Radius Kartu**: `14 px` - `18 px`.
* **Radius Tombol**: `10 px` - `12 px`.
* **Shadow**: `0px 4px 12px rgba(0, 0, 0, 0.04)`.
