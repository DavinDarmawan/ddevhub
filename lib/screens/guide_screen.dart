import 'package:flutter/material.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        foregroundColor: const Color(0xFF0F172A),
        title: const Text(
          'Panduan Penggunaan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        children: [
          // Banner Sambutan
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4F46E5).withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selamat Datang di DDev Hub! 👋',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Asisten pintar mahasiswa UTB untuk memantau tugas, jadwal, dan IPK dengan mudah.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFFE0E7FF),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          const Text(
            'Langkah Mudah Memulai',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 14),

          _buildStepCard(
            stepNumber: '1',
            icon: Icons.key_rounded,
            iconColor: const Color(0xFF4F46E5),
            bgColor: const Color(0xFFEEF2FF),
            title: 'Login & Ganti Kata Sandi',
            description:
                'Masuk ke aplikasi menggunakan NIM dan kata sandi yang telah diberikan. Demi keamanan privasi, buka menu Profil lalu tekan "Ganti Kata Sandi" untuk membuat kata sandi baru.',
            tip: 'Kata sandi minimal terdiri dari 6 karakter.',
          ),
          const SizedBox(height: 14),

          _buildStepCard(
            stepNumber: '2',
            icon: Icons.sync_rounded,
            iconColor: const Color(0xFF10B981),
            bgColor: const Color(0xFFD1FAE5),
            title: 'Hubungkan Akun E-Learning UTB',
            description:
                'Buka tab Profil > pilih "Perbarui Sesi E-Learning". Masuk dengan akun E-Learning UTB resmi Anda. Setelah berhasil masuk, lalu klik "Beranda" di E-Learning. Aplikasi akan otomatis menangkap sesi login Anda dan mengunduh seluruh jadwal mata kuliah serta tugas aktif Anda.',
            tip: 'Jika kampus mereset sesi berkala, cukup buka Profil dan klik tombol perbarui sekali lagi.',
          ),
          const SizedBox(height: 14),

          _buildStepCard(
            stepNumber: '3',
            icon: Icons.checklist_rounded,
            iconColor: const Color(0xFFF59E0B),
            bgColor: const Color(0xFFFEF3C7),
            title: 'Pantau Tugas & Pengingat Deadline',
            description:
                'Pada tab Beranda (Tugas), Anda bisa melihat progres pengerjaan tugas, status "Selesai", "Belum Selesai", dan "Lewat Batas".\n\nSistem otomatis mengirim notifikasi ke HP Anda pada H-1 hari, H-3 jam, dan H-1 jam sebelum batas pengumpulan tugas.',
            tip: 'Tarik ke bawah (pull-to-refresh) di beranda untuk memperbarui status pengerjaan tugas.',
          ),
          const SizedBox(height: 14),

          _buildStepCard(
            stepNumber: '4',
            icon: Icons.calendar_month_rounded,
            iconColor: const Color(0xFF0284C7),
            bgColor: const Color(0xFFE0F2FE),
            title: 'Cek Jadwal Kuliah Mingguan',
            description:
                'Buka tab Jadwal untuk melihat jadwal kelas dari hari Senin sampai Sabtu lengkap dengan jam mulai, nama dosen pengampu, dan ruang kelas/kuliah online.',
            tip: 'Tekan tombol "Ke Kalender" untuk memasukkan jadwal ke Google Calendar HP Anda dalam 1 klik!',
          ),
          const SizedBox(height: 14),

          _buildStepCard(
            stepNumber: '5',
            icon: Icons.school_rounded,
            iconColor: const Color(0xFF8B5CF6),
            bgColor: const Color(0xFFEDE9FE),
            title: 'Kalkulator IPK & Simulasi Nilai',
            description:
                'Akses melalui kartu IPK di Beranda atau tombol di menu Profil:\n• Riwayat IPS: Simpan nilai IPS semester 1, 2, dst. IPK kumulatif akan otomatis terhitung dan muncul di beranda.\n• Simulasi Nilai: Masukkan mata kuliah semester ini dan hitung target huruf mutu (A, B, C) untuk mencapai target IPK kelulusan.',
            tip: 'Data riwayat IPS disimpan aman di HP Anda secara otomatis.',
          ),
          const SizedBox(height: 14),

          _buildStepCard(
            stepNumber: '6',
            icon: Icons.chat_bubble_outline_rounded,
            iconColor: const Color(0xFFEC4899),
            bgColor: const Color(0xFFFCE7F3),
            title: 'Obrolan dengan Admin & Teman',
            description:
                'Gunakan tab Obrolan untuk mengirim pesan langsung kepada Admin atau teman sekelas secara real-time. Pesan baru akan otomatis naik ke posisi teratas dengan lencana pesan masuk.',
            tip: 'Jika ada kendala akun atau tugas salah, Anda bisa langsung chat Admin di sini.',
          ),
          const SizedBox(height: 28),

          // FAQ Section
          const Text(
            'Pertanyaan yang Sering Diajukan (FAQ)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 14),

          _buildFaqItem(
            question: 'Apakah tugas yang dikerjakan di web E-Learning akan otomatis terupdate di sini?',
            answer:
                'Ya! Begitu Anda selesai mengunggah tugas di portal E-Learning kampus, buka aplikasi ini dan tarik layar beranda ke bawah (refresh), status tugas akan langsung berubah menjadi "Selesai Aman".',
          ),
          _buildFaqItem(
            question: 'Mengapa mata kuliah atau tugas saya kosong saat pertama kali masuk?',
            answer:
                'Pastikan Anda sudah mengklik tombol "Perbarui Sesi E-Learning" di menu Profil atau tombol di halaman Jadwal dan berhasil login ke portal kampus.',
          ),
          _buildFaqItem(
            question: 'Bagaimana jika saya lupa kata sandi akun aplikasi?',
            answer:
                'Hubungi Admin / Komti kelas Anda melalui WhatsApp atau mintalah teman sekelas Anda untuk mengabari Admin agar kata sandi Anda direset melalui panel Admin.',
          ),
          const SizedBox(height: 20),

          // Footer
          Center(
            child: Text(
              'Butuh bantuan lebih lanjut? Hubungi Admin kelas via Obrolan.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  static Widget _buildStepCard({
    required String stepNumber,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String description,
    required String tip,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Icon(icon, color: iconColor, size: 20),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LANGKAH $stepNumber',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: iconColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF475569),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_outline_rounded, size: 15, color: Color(0xFFF59E0B)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tip,
                    style: const TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildFaqItem({required String question, required String answer}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Theme(
        data: ThemeData(dividerColor: Colors.transparent),
        child: ExpansionTile(
          iconColor: const Color(0xFF4F46E5),
          collapsedIconColor: const Color(0xFF94A3B8),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          title: Text(
            question,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                answer,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
