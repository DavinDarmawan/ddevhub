import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/auth_service.dart';
import '../services/utb_sync_service.dart';

class ConnectUtbWebview extends StatefulWidget {
  final bool autoMode;
  const ConnectUtbWebview({super.key, this.autoMode = false});

  @override
  State<ConnectUtbWebview> createState() => _ConnectUtbWebviewState();
}

class _ConnectUtbWebviewState extends State<ConnectUtbWebview> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _isSuccess = false;
  bool _isSyncing = false;
  bool _autoModeTimedOut = false;
  String _syncStatus = 'Memeriksa sesi login...';

  @override
  void initState() {
    super.initState();

    // Bersihkan sesi cookie lama di webview agar sesi kadaluwarsa tidak memicu deteksi palsu
    WebViewCookieManager().clearCookies();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'PasswordInterceptor',
        onMessageReceived: (JavaScriptMessage msg) async {
          final pass = msg.message.trim();
          final user = AuthService.currentUser;
          if (pass.isNotEmpty && user != null) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('utb_elearning_pass_${user.nim}', pass);
            debugPrint('Berhasil merekam sandi E-Learning untuk NIM ${user.nim}');
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (!_isSyncing) setState(() => _isLoading = true);
            _checkIfLoggedIn(url);
          },
          onPageFinished: (url) {
            if (!_isSyncing) setState(() => _isLoading = false);
            _checkIfLoggedIn(url);
            if (url.contains('/mahasiswa/login')) {
              _tryAutoFill();
            }
          },
          onUrlChange: (change) {
            if (change.url != null) _checkIfLoggedIn(change.url!);
          },
        ),
      )
      ..loadRequest(Uri.parse('https://elearning.utb-univ.ac.id/mahasiswa/login'));
  }

  Future<void> _tryAutoFill() async {
    final user = AuthService.currentUser;
    if (user == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedPass = prefs.getString('utb_elearning_pass_${user.nim}');
      final nim = user.nim;

      final js = '''
        (function() {
          var u = document.getElementById('usernameInput');
          var p = document.getElementById('password');
          var btn = document.querySelector('button[type="submit"]') || document.querySelector('.btn-login');
          var form = document.querySelector('form');

          function sendPass() {
            if (p && p.value) {
              try {
                PasswordInterceptor.postMessage(p.value);
              } catch(_) {}
            }
          }

          if (p && !p._hasInterceptor) {
            p._hasInterceptor = true;
            p.addEventListener('input', sendPass);
            p.addEventListener('change', sendPass);
          }
          if (btn && !btn._hasInterceptor) {
            btn._hasInterceptor = true;
            btn.addEventListener('click', sendPass);
          }
          if (form && !form._hasInterceptor) {
            form._hasInterceptor = true;
            form.addEventListener('submit', sendPass);
          }

          if (u) {
            u.value = "$nim";
            u.dispatchEvent(new Event('input', { bubbles: true }));
            u.dispatchEvent(new Event('change', { bubbles: true }));
          }

          ${savedPass != null && savedPass.isNotEmpty ? '''
          if (p) {
            p.value = "$savedPass";
            p.dispatchEvent(new Event('input', { bubbles: true }));
            p.dispatchEvent(new Event('change', { bubbles: true }));
            sendPass();
          }
          ''' : ''}
        })();
      ''';
      await _controller.runJavaScript(js);
    } catch (_) {}
  }

  Future<void> _checkIfLoggedIn(String url) async {
    if (_isSuccess || _isSyncing) return;

    // Jangan anggap login jika masih berada di halaman login!
    if (url.contains('/mahasiswa/login')) {
      return;
    }

    // Hanya anggap login jika URL sudah masuk ke beranda mahasiswa
    final bool isAtDashboard = url.contains('/mahasiswa/beranda') || (url.contains('/mahasiswa/') && !url.contains('/login'));
    if (!isAtDashboard) return;

    final cookieManager = WebViewCookieManager();
    final cookies = await cookieManager.getCookies(domain: Uri.parse('https://elearning.utb-univ.ac.id'));
    if (cookies.isEmpty) return;

    final hasAuth = cookies.any((c) => c.name == '9121522' || c.name == '712162213' || c.name == 'cw_conversation');
    if (!hasAuth) return;

    _isSuccess = true;
    setState(() {
      _isSyncing = true;
      _syncStatus = 'Menyimpan sesi & mengunduh tugas kelas...';
    });

    // Coba rekam sandi yang diketik agar di sesi berikutnya otomatis login
    try {
      final typedPass = await _controller.runJavaScriptReturningResult(
        "(function() { var p = document.getElementById('password'); return p ? p.value : ''; })()"
      );
      final cleanPass = typedPass.toString().replaceAll('"', '').trim();
      final user = AuthService.currentUser;
      if (cleanPass.isNotEmpty && user != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('utb_elearning_pass_${user.nim}', cleanPass);
      }
    } catch (_) {}

    final cookieStr = cookies.map((c) => '${c.name}=${c.value}').join('; ');
    final user = AuthService.currentUser;

    if (user != null) {
      await AuthService.updateCookie(user.nim, cookieStr);

      // Tarik semua matakuliah & tugas milik mahasiswa yang sedang login
      final status = await UtbSyncService.syncForStudent(nim: user.nim, cookie: cookieStr);

      if (status == SyncStatus.success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('🎉 Berhasil menyambungkan akun & tugas E-Learning UTB!'),
              backgroundColor: Color(0xFF10B981),
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        // Jika gagal sinkron (misal cookie belum aktif penuh), kembalikan ke webview
        if (mounted) {
          setState(() {
            _isSuccess = false;
            _isSyncing = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('⚠️ Sesi belum sepenuhnya aktif. Silakan klik "Beranda" di web E-Learning.'),
              backgroundColor: Color(0xFFE11D48),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool showAutoSplash = widget.autoMode && !_autoModeTimedOut && !_isSuccess;

    return Scaffold(
      appBar: AppBar(
        title: Text(showAutoSplash ? 'Sinkronisasi Otomatis' : 'Login E-Learning UTB',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        actions: [
          if (!showAutoSplash)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => _controller.reload(),
            ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading && !_isSyncing && !showAutoSplash)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(color: Color(0xFF4F46E5)),
            ),
          // Auto-sync splash overlay
          if (showAutoSplash)
            Container(
              color: Colors.white,
              width: double.infinity,
              height: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Center(
                        child: Icon(Icons.sync_rounded, color: Color(0xFF4F46E5), size: 36),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Menyinkronkan Sesi Kampus',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sedang memperbarui cookie E-Learning otomatis dengan sandi tersimpan...',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: const Color(0xFF64748B),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF4F46E5)),
                    ),
                    const SizedBox(height: 28),
                    TextButton(
                      onPressed: () => setState(() => _autoModeTimedOut = true),
                      child: const Text('Buka Tampilan Manual', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
          // Syncing overlay
          if (_isSyncing)
            Container(
              color: Colors.black.withValues(alpha: 0.45),
              child: Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 32),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: Color(0xFF4F46E5)),
                      const SizedBox(height: 18),
                      Text(
                        'Menyinkronkan Akun Kampus',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _syncStatus,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isSyncing = false;
                            _isSuccess = false;
                          });
                        },
                        child: const Text(
                          'Batalkan',
                          style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
