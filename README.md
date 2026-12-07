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
* **Sinkronisasi Otomatis E-Learning:** Mengambil data tugas aktif dari portal kampus secara langsung.
* **Filter Pintar:** Kategori *Perlu Tindakan (Deadline Dekat)*, *Belum Dikerjakan*, dan *Selesai*.
* **Hitung Mundur Akurat:** Menghitung sisa hari, jam, dan menit batas pengumpulan tugas.
* **1-Tap Sync Google Calendar:** Memasukkan jadwal tugas langsung ke aplikasi Google Calendar di smartphone dengan sekali klik.

### 2. 🔔 Notifikasi Lokal Tanpa Internet (*Heads-Up Local Reminder*)
* Sistem alarm otomatis menjadwalkan notifikasi HP pada **H-1 hari, H-3 jam, dan H-1 jam** sebelum tugas berakhir.
* Notifikasi suara dan getar tetap berdering meskipun aplikasi sedang ditutup atau minim sinyal internet.

### 3. 📅 Jadwal Kuliah Mingguan & Informasi Dosen
* Kalender interaktif perkuliahan per hari (Senin s.d. Sabtu).
* Menampilkan detail jam perkuliahan, kode ruangan, dan nama dosen pengampu.

### 4. 📊 Kalkulator & Simulasi IPK Berstandar Resmi UTB
* **Tarik Otomatis Mata Kuliah Aktif:** Langsung menyinkronkan mata kuliah semester berjalan ke dalam daftar simulasi tanpa input manual.
* **Standar Konversi Nilai Resmi UTB:**
  * **A** (4.00) — Amat Baik
  * **AB** (3.50) — Antara Baik dan Sangat Baik
  * **B** (3.00) — Baik
  * **BC** (2.50) — Antara Cukup dan Baik
  * **C** (2.00) — Cukup
  * **D** (1.00) — Hampir Cukup
  * **E** (0.00) — Kurang / Gagal
* **Proyeksi IPK Baru:** Menghitung estimasi IPS dan dampaknya terhadap predikat kelulusan (*Cum Laude*).

### 5. 💬 Obrolan Kampus Terbuka & Pesan Pribadi (*Real-time Chat*)
* **Ruang Diskusi Komunitas:** Forum terbuka seluruh mahasiswa UTB.
* **Direct Message (DM):** Komunikasi langsung mahasiswa dengan admin pengembang.
* Didukung teknologi **WebSockets** sehingga pesan terkirim dan diterima secara instan (*millisecond latency*).

### 6. 📚 Repositori Modul & Materi Kuliah
* Arsip slide PPT, modul dokumen, dan PDF perkuliahan yang tersusun rapi per nomor pertemuan.

### 7. 🛡️ Keamanan Akun Mahasiswa
* Validasi NIM unik untuk setiap akun mahasiswa.
* Kebijakan keamanan kata sandi terpisah dari password E-Learning kampus untuk menjaga integritas privasi akun universitas.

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
git clone https://github.com/USERNAME_ANDA/utb-tracker-mobile.git
cd utb-tracker-mobile
```

### 3. Pasang Dependencies
```bash
flutter pub get
```

### 4. Jalankan Aplikasi
```bash
flutter run
```

### 5. Kompilasi Installer APK (*Build Release APK*)
```bash
flutter build apk --release
```
*File APK siap install akan berada di folder: `build/app/outputs/flutter-apk/app-release.apk`*

---

## 📄 Lisensi (*License*)

Proyek ini didistribusikan di bawah lisensi **MIT License**. Silakan gunakan, pelajari, dan kembangkan dengan mencantumkan atribusi kepada pembuat asli.

---

<p align="center">
  Dibuat dengan ❤️ oleh <b>Davin Darmawan</b> untuk Mahasiswa <b>Universitas Teknologi Bandung</b>.
</p>
