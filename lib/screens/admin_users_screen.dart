import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late Future<List<UserModel>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = AuthService.fetchUsers();
  }

  void _showAddUserDialog() {
    final nimCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final classCtrl = TextEditingController(text: 'TIF RP 24A CID');
    final passCtrl = TextEditingController(text: '123456');
    String role = 'student';
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    '➕ Tambah Mahasiswa Baru',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Buatkan akun mahasiswa baru agar bisa login dan melihat tugas.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 18),

                  // NIM
                  _buildTextField('NIM Mahasiswa', nimCtrl, 'Contoh: 24552011311', isNumber: true),
                  const SizedBox(height: 12),

                  // Name
                  _buildTextField('Nama Lengkap', nameCtrl, 'Contoh: Ahmad Fauzi'),
                  const SizedBox(height: 12),

                  // Class
                  _buildTextField('Nama Kelas / Jurusan', classCtrl, 'Contoh: TIF RP 24A CID'),
                  const SizedBox(height: 12),

                  // Password
                  _buildTextField('Kata Sandi Awal', passCtrl, 'Contoh: 123456'),
                  const SizedBox(height: 14),

                  // Role Selector
                  Row(
                    children: [
                      const Text('Role Akses:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 12),
                      ChoiceChip(
                        label: const Text('Mahasiswa'),
                        selected: role == 'student',
                        onSelected: (val) => setModalState(() => role = 'student'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Admin'),
                        selected: role == 'admin',
                        onSelected: (val) => setModalState(() => role = 'admin'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () async {
                              final nim = nimCtrl.text.trim();
                              final name = nameCtrl.text.trim();
                              final pass = passCtrl.text.trim();
                              final cName = classCtrl.text.trim();

                              if (nim.isEmpty || name.isEmpty || pass.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Harap lengkapi semua kolom!')),
                                );
                                return;
                              }

                              final messenger = ScaffoldMessenger.of(this.context);
                              setModalState(() => isLoading = true);
                              final ok = await AuthService.createUser(
                                nim: nim,
                                name: name,
                                password: pass,
                                className: cName,
                                role: role,
                              );
                              if (!ctx.mounted) return;
                              setModalState(() => isLoading = false);

                              if (ok) {
                                Navigator.pop(ctx);
                                if (mounted) {
                                  setState(() {
                                    _usersFuture = AuthService.fetchUsers();
                                  });
                                }
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text('Akun mahasiswa $name berhasil dibuat!'),
                                    backgroundColor: const Color(0xFF10B981),
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: isLoading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Simpan Akun Mahasiswa', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showEditUserDialog(UserModel user) {
    final nameCtrl = TextEditingController(text: user.name);
    final classCtrl = TextEditingController(text: user.className ?? 'TIF RP 24A CID');
    final passCtrl = TextEditingController(text: user.password ?? '');
    String role = user.role;
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).viewInsets.bottom + 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '✏️ Edit Akun Mahasiswa',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                      IconButton(
                        onPressed: () => _confirmDeleteUser(ctx, user),
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                        tooltip: 'Hapus Mahasiswa',
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Perbarui data untuk akun NIM: ${user.nim}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 18),

                  // NIM (Read-Only)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('NIM (Kunci Unik - Tidak Dapat Diubah)',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Text(
                          user.nim,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Name
                  _buildTextField('Nama Lengkap', nameCtrl, 'Contoh: Ahmad Fauzi'),
                  const SizedBox(height: 12),

                  // Class
                  _buildTextField('Nama Kelas / Jurusan', classCtrl, 'Contoh: TIF RP 24A CID'),
                  const SizedBox(height: 12),

                  // Password
                  _buildTextField('Kata Sandi Baru (Opsional)', passCtrl, 'Ubah sandi login (min 6 karakter)'),
                  const SizedBox(height: 14),

                  // Role Selector
                  Row(
                    children: [
                      const Text('Role Akses:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 12),
                      ChoiceChip(
                        label: const Text('Mahasiswa'),
                        selected: role == 'student',
                        onSelected: (val) => setModalState(() => role = 'student'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Admin'),
                        selected: role == 'admin',
                        onSelected: (val) => setModalState(() => role = 'admin'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () async {
                              final name = nameCtrl.text.trim();
                              final pass = passCtrl.text.trim();
                              final cName = classCtrl.text.trim();

                              if (name.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Nama lengkap tidak boleh kosong!')),
                                );
                                return;
                              }

                              final messenger = ScaffoldMessenger.of(this.context);
                              setModalState(() => isLoading = true);
                              final ok = await AuthService.updateUser(
                                nim: user.nim,
                                name: name,
                                className: cName,
                                password: pass.isNotEmpty ? pass : null,
                                role: role,
                              );
                              if (!ctx.mounted) return;
                              setModalState(() => isLoading = false);

                              if (ok) {
                                Navigator.pop(ctx);
                                if (mounted) {
                                  setState(() {
                                    _usersFuture = AuthService.fetchUsers();
                                  });
                                }
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text('Akun $name berhasil diperbarui!'),
                                    backgroundColor: const Color(0xFF10B981),
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4F46E5),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: isLoading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Simpan Perubahan', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _confirmDeleteUser(BuildContext modalCtx, UserModel user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Akun Mahasiswa?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Text('Akun ${user.name} (NIM: ${user.nim}) akan dihapus secara permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              Navigator.pop(modalCtx);
              final ok = await AuthService.deleteUser(user.nim);
              if (ok && mounted) {
                setState(() {
                  _usersFuture = AuthService.fetchUsers();
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Akun ${user.name} berhasil dihapus!'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController ctrl, String hint, {bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: const Text('Panel Admin (Kelola Mahasiswa)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddUserDialog,
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Tambah Mahasiswa', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      ),
      body: FutureBuilder<List<UserModel>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF4F46E5)));
          }

          final users = snapshot.data ?? [];
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
            itemCount: users.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final u = users[index];
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _showEditUserDialog(u),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: u.isAdmin ? const Color(0xFF7C3AED) : const Color(0xFFEEF2FF),
                            child: Text(
                              u.name.isNotEmpty ? u.name[0].toUpperCase() : 'M',
                              style: TextStyle(color: u.isAdmin ? Colors.white : const Color(0xFF4338CA), fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        u.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: u.isAdmin ? const Color(0xFFF3E8FF) : const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        u.isAdmin ? 'ADMIN' : 'MAHASISWA',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: u.isAdmin ? const Color(0xFF7C3AED) : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${u.nim} • ${u.className ?? "-"}',
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_note_rounded, color: Color(0xFF4F46E5), size: 22),
                            tooltip: 'Edit Akun',
                            onPressed: () => _showEditUserDialog(u),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
