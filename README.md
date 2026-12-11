<p align="center">
  <img src="assets/app_logo.png" width="100" height="100" alt="DDev Hub Logo" style="border-radius: 24px;" />
</p>

<h1 align="center">🎓 DDev Hub — Smart Academic & E-Learning Companion</h1>
<p align="center">
  <b>Asisten Cerdas Akademik & Pemantau E-Learning Terpadu untuk Mahasiswa Universitas Teknologi Bandung (UTB)</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-v3.0+-02569B?logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-v3.0+-0175C2?logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Supabase-PostgreSQL-3ECF8E?logo=supabase&logoColor=white" alt="Supabase" />
  <img src="https://img.shields.io/badge/Material_Design-3-7C3AED?logo=materialdesign&logoColor=white" alt="Material 3" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web-4F46E5" alt="Platform" />
  <img src="https://img.shields.io/badge/License-MIT-green.svg" alt="License" />
</p>

<p align="center">
  <a href="https://github.com/DavinDarmawan/ddevhub/releases/latest">
    <img src="https://img.shields.io/badge/📥_Download_APK_(Android)-v1.0.0-4F46E5?style=for-the-badge&logo=android&logoColor=white" alt="Download DDev Hub APK" />
  </a>
</p>

---

## 📲 Cara Langsung Pakai di HP Android (Tanpa Coding)

1. **Download Aplikasi:** Klik tombol **`📥 Download APK (Android)`** di atas (atau buka menu **Releases** di sebelah kanan).
2. **Install di HP:** Buka file `.apk` yang sudah terunduh. Jika muncul peringatan keamanan, pilih **Izinkan dari sumber ini (*Allow from this source*)** lalu klik **Install**.
3. **Daftar & Mulai:** Buka **DDev Hub**, pilih tab **Daftar Baru**, masukkan Nama, NIM, dan Kelas Anda (gunakan kata sandi berbeda dari E-Learning UTB), lalu klik **Daftar & Masuk**.

---

## 📌 Tentang Proyek (*About The Project*)

**DDev Hub** adalah aplikasi mobile cerdas yang dirancang untuk mengatasi permasalahan mahasiswa perguruan tinggi dalam mengelola kehidupan perkuliahan, khususnya di lingkungan **Universitas Teknologi Bandung (UTB)**. 

Banyak mahasiswa sering melewatkan batas waktu pengumpulan tugas di portal web kampus (*E-Learning*), lupa jadwal ruang perkuliahan, kehilangan materi slide kuliah, hingga kesulitan memprediksi target Indeks Prestasi Kumulatif (IPK). 

DDev Hub mengintegrasikan seluruh ekosistem perkuliahan ke dalam satu genggaman dengan performa tinggi, realtime, dan aman.

> 👨‍💻 **Pengembang Utama:**  
> **Davin Darmawan**  
> *Program Studi Teknik Informatika — Universitas Teknologi Bandung (UTB)*  
> NIM: `24552011310` | Kelas: `TIF RP 24A CID`

---

## 🚀 Fitur Unggulan (*Key Features*)

### 1. 🎯 Pemantau Tugas Pintar (*Smart Task Tracker*)
* **Sinkronisasi Paralel E-Learning Cepat:** Menarik data tugas, jadwal, dan materi kuliah secara paralel (`Future.wait`) dengan batas waktu (*HTTP Timeout 10 detik*), memangkas waktu sinkronisasi menjadi hanya beberapa detik.
* **Filter Pintar:** Kategori *Perlu Tindakan (Deadline Dekat)*, *Belum Dikerjakan*, *Terlewat*, dan *Selesai*.
* **Hitung Mundur Akurat:** Menghitung sisa hari, jam, dan menit batas pengumpulan tugas.
* **1-Tap Sync Google Calendar:** Memasukkan jadwal tugas langsung ke aplikasi Google Calendar di smartphone dengan sekali klik.

### 2. 🔔 Pengingat Deadline & Notifikasi Latar Belakang
* Sistem penjadwalan otomatis berjalan senyap di latar belakang (tanpa memenuhi tampilan Profil) untuk menjadwalkan notifikasi HP pada **H-1 hari, H-3 jam, dan H-1 jam** sebelum batas pengumpulan tugas berakhir.
* Notifikasi *heads-up* (suara & getar) tetap aktif untuk peringatan deadline maupun pesan obrolan masuk.

### 3. 📅 Jadwal Kuliah Mingguan & Rekap Presensi
* Kalender interaktif perkuliahan per hari (Senin s.d. Sabtu) lengkap dengan jam kuliah, ruangan, dan dosen pengampu.
* Pengingat jadwal masuk kuliah otomatis dan rekap kehadiran mahasiswa.

### 4. 📊 Kalkulator & Simulasi IPK Berstandar Resmi UTB
* **Tarik Otomatis Mata Kuliah Aktif:** Langsung menyinkronkan mata kuliah yang sedang diambil di semester berjalan ke dalam daftar simulasi (*zero dummy data*).
* **Standar Konversi Nilai Resmi UTB:**
  * **A** (4.00) — Amat Baik
  * **AB** (3.50) — Antara Baik dan Sangat Baik
  * **B** (3.00) — Baik
  * **BC** (2.50) — Antara Cukup dan Baik
  * **C** (2.00) — Cukup
  * **D** (1.00) — Hampir Cukup
  * **E** (0.00) — Kurang / Gagal
* **Proyeksi IPK Baru:** Menghitung estimasi IPS, total SKS, dan dampaknya terhadap predikat kelulusan (*Cum Laude*), serta dapat langsung disimpan ke riwayat semester.

### 5. 💬 Obrolan Kampus Terbuka & Pesan Pribadi (*Real-time Chat*)
* **Ruang Diskusi Komunitas & DM:** Forum terbuka seluruh mahasiswa UTB serta pesan pribadi langsung (*Direct Message*) dengan admin pengembang.
* **Tampilan Pesan Terbaru:** Menggunakan `ListView(reverse: true)` sehingga pesan terbaru selalu berada di bawah, mendukung *scroll* bebas ke atas/bawah, dan dilengkapi tombol lompat cepat ke pesan terbaru (`[↓]`).
* **Notifikasi Pesan Masuk:** Didukung **Supabase Realtime (WebSockets)** dan notifikasi *heads-up* saat ada pesan baru.

### 6. 📚 Repositori Modul & Materi Kuliah
* Arsip slide PPT, modul dokumen, dan PDF perkuliahan yang tersusun rapi per nomor pertemuan serta dapat dibuka langsung di HP.

### 7. 🛡️ Keamanan & Registrasi Mandiri Mahasiswa
* **Mode Masuk & Daftar Baru:** Mahasiswa baru dapat langsung mendaftar secara mandiri menggunakan Nama Lengkap, NIM unik, dan Kelas (contoh: `TIF RP 24A CID`).
* **Peringatan Keamanan Sandi:** Sistem mewajibkan kata sandi akun DDev Hub **berbeda** dengan password akun E-Learning UTB demi keamanan privasi mahasiswa.
* **Proteksi API Key:** Kunci akses Supabase dikelola melalui `--dart-define` sehingga bebas dari kebocoran *secret key* di repositori publik.

---

## 🏗️ Arsitektur Sistem (*System Architecture*)

```mermaid
flowchart TD
    subgraph Client["Frontend Client (Flutter Mobile)"]
        UI["Flutter Material 3 UI"]
        Bloc["State & Notification Service"]
        InApp["InAppWebView (Campus Sync)"]
        Local["Local Storage (SharedPreferences)"]
    end

    subgraph Cloud["Backend Infrastructure (Supabase Cloud)"]
        Auth["Supabase Auth (Role: Admin / Student)"]
        DB[(PostgreSQL Database)]
        WS["WebSockets Realtime Engine"]
        REST["RESTful API (PostgREST)"]
    end

    subgraph Campus["Ekosistem Kampus UTB"]
        LMS["Portal E-Learning UTB"]
    end

    UI --> Bloc
    Bloc <-->|HTTPS REST API| REST
    Bloc <-->|Instant Messaging| WS
    REST --> DB
    WS --> DB
    InApp <-->|Session Cookie Bridge| LMS
    InApp -->|Parsed JSON Tasks & Courses| Bloc
    Bloc <--> Local
```

---

## 💻 Teknologi yang Digunakan (*Tech Stack*)

| Lapisan | Komponen / Pustaka | Keterangan |
| :--- | :--- | :--- |
| **Framework** | **Flutter 3.x (Google)** | Cross-Platform Mobile UI Framework |
| **Bahasa Pemrograman** | **Dart 3.x** | Null-safe modern client programming language |
| **Backend & Database** | **Supabase Cloud (PostgreSQL)** | BaaS, RLS Policies, REST API |
| **Realtime Protocol** | **WebSockets** | Instant campus chat synchronization |
| **State & Local Storage** | **SharedPreferences** | Local caching & session persistence |
| **Sistem Notifikasi** | **Flutter Local Notifications** | Background native alarms & reminders |
| **Desain Antarmuka** | **Material Design 3 & Google Fonts** | Inter & Plus Jakarta Sans Typography |

---

## 📂 Struktur Direktori Proyek (*Project Structure*)

```text
utb-tracker-mobile/
├── assets/                 # Aset grafis, logo aplikasi, dan ikon
├── lib/
│   ├── main.dart           # Titik awal masuk aplikasi & inisialisasi layanan
│   ├── models/             # Data class model (Task, Course, User, Message, GPA)
│   │   ├── attendance_model.dart
│   │   ├── course_model.dart
│   │   ├── gpa_model.dart
│   │   ├── material_model.dart
│   │   ├── message_model.dart
│   │   ├── task_model.dart
│   │   └── user_model.dart
│   ├── screens/            # Tampilan antarmuka layar utama aplikasi
│   │   ├── admin_users_screen.dart
│   │   ├── chat_list_screen.dart
│   │   ├── chat_room_screen.dart
│   │   ├── connect_utb_webview.dart
│   │   ├── gpa_screen.dart
│   │   ├── guide_screen.dart
│   │   ├── home_screen.dart
│   │   ├── login_screen.dart
│   │   ├── main_navigation_screen.dart
│   │   ├── profile_screen.dart
│   │   └── schedule_screen.dart
│   ├── services/           # Logika integrasi backend, database, & scraping
│   │   ├── auth_service.dart
│   │   ├── chat_service.dart
│   │   ├── gpa_service.dart
│   │   ├── notification_service.dart
│   │   ├── supabase_service.dart
│   │   └── utb_sync_service.dart
│   └── widgets/            # Komponen UI modular (Cards, Sheets, Avatars, Banner)
├── android/                # Konfigurasi native Android (Gradle & Manifest)
├── web/                    # Konfigurasi Progressive Web App (PWA)
├── pubspec.yaml            # Manajemen package dependencies & assets
└── README.md               # Dokumentasi lengkap proyek
```

---

## ⚙️ Panduan Instalasi (*Getting Started*)

### 1. Prasyarat (*Prerequisites*)
* Pastikan komputer sudah terpasang **Flutter SDK** (versi `^3.0.0` atau terbaru) dan **Dart SDK**.
* Perangkat Android / Emulator yang terhubung (*USB Debugging aktif*).

### 2. Kloning Repositori (*Clone Repository*)
```bash
git clone https://github.com/DavinDarmawan/ddevhub.git
cd ddevhub
```

### 3. Pasang Dependencies
```bash
flutter pub get
```

### 4. Jalankan Aplikasi
```bash
flutter run --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_KEY
```

### 5. Kompilasi Installer APK (*Build Release APK*)
```bash
flutter build apk --release --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_KEY
```
*File APK siap install akan berada di folder: `build/app/outputs/flutter-apk/app-release.apk`*

---

## 📄 Lisensi (*License*)

Proyek ini didistribusikan di bawah lisensi **MIT License**. Silakan gunakan, pelajari, dan kembangkan dengan mencantumkan atribusi kepada pembuat asli.

---

<p align="center">
  Dibuat dengan ❤️ oleh <b>Davin Darmawan</b> untuk Mahasiswa <b>Universitas Teknologi Bandung</b>.
</p>
