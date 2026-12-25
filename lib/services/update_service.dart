import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'notification_service.dart';

class AppUpdateInfo {
  final String latestVersion;
  final String tagName;
  final String downloadUrl;
  final String releasePageUrl;
  final String releaseNotes;
  final String? assetUpdatedAt;

  AppUpdateInfo({
    required this.latestVersion,
    required this.tagName,
    required this.downloadUrl,
    required this.releasePageUrl,
    required this.releaseNotes,
    this.assetUpdatedAt,
  });

  String get uniqueKey => '${tagName}_${assetUpdatedAt ?? ""}';
}

class UpdateService {
  static const String currentVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.1',
  );
  static const String currentBuildTime = String.fromEnvironment(
    'BUILD_TIME',
    defaultValue: '',
  );

  static const String _latestReleaseApi =
      'https://api.github.com/repos/DavinDarmawan/ddevhub/releases/latest';
  static const String _fallbackReleaseUrl =
      'https://github.com/DavinDarmawan/ddevhub/releases/latest';
  static const String _dismissedKey = 'ddev_dismissed_update_key';
  static const String _notifiedKey = 'ddev_notified_update_key';

  /// Cek apakah ada rilis terbaru di GitHub Releases.
  static Future<AppUpdateInfo?> checkForUpdate({bool ignoreDismissed = false}) async {
    try {
      final response = await http.get(
        Uri.parse(_latestReleaseApi),
        headers: {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'DDev-Hub-Android-App',
        },
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final tagName = (data['tag_name'] as String? ?? '').trim();
      if (tagName.isEmpty) return null;

      final latestVersion = tagName.replaceFirst(RegExp(r'^[vV]'), '');
      final releasePageUrl = data['html_url'] as String? ?? _fallbackReleaseUrl;
      final releaseNotes = (data['body'] as String? ?? '').trim();

      String downloadUrl = releasePageUrl;
      String? assetUpdatedAt;

      final assets = data['assets'] as List? ?? [];
      for (final asset in assets) {
        final name = (asset['name'] as String? ?? '').toLowerCase();
        if (name.endsWith('.apk')) {
          downloadUrl = asset['browser_download_url'] as String? ?? releasePageUrl;
          assetUpdatedAt = asset['updated_at'] as String?;
          break;
        }
      }

      final bool hasNewerVersion = _isNewerVersion(latestVersion, currentVersion);
      final bool hasNewerSameTagBuild = _isNewerBuildOnSameTag(
        latestVersion,
        currentVersion,
        assetUpdatedAt,
      );

      if (!hasNewerVersion && !hasNewerSameTagBuild) {
        return null;
      }

      final info = AppUpdateInfo(
        latestVersion: latestVersion,
        tagName: tagName,
        downloadUrl: downloadUrl,
        releasePageUrl: releasePageUrl,
        releaseNotes: releaseNotes.isNotEmpty
            ? releaseNotes
            : 'Pembaruan performa, perbaikan bug, dan peningkatan fitur DDev Hub tersedia.',
        assetUpdatedAt: assetUpdatedAt,
      );

      if (!ignoreDismissed) {
        final prefs = await SharedPreferences.getInstance();
        final dismissed = prefs.getString(_dismissedKey);
        if (dismissed == info.uniqueKey) {
          return null;
        }
      }

      return info;
    } catch (e) {
      debugPrint('Update check error: $e');
      return null;
    }
  }

  /// Cek update otomatis saat aplikasi dibuka, kirim notifikasi + tampilkan dialog.
  static Future<void> checkAndPrompt(BuildContext context) async {
    final info = await checkForUpdate(ignoreDismissed: false);
    if (info == null) return;

    // Kirim notifikasi lokal heads-up sekali per versi baru
    final prefs = await SharedPreferences.getInstance();
    final lastNotified = prefs.getString(_notifiedKey);
    if (lastNotified != info.uniqueKey) {
      await prefs.setString(_notifiedKey, info.uniqueKey);
      await NotificationService.showInstantNotification(
        id: 9901,
        title: '🚀 Pembaruan DDev Hub v${info.latestVersion} Tersedia!',
        body: 'Versi terbaru sudah rilis di GitHub. Ketuk untuk mengunduh pembaruan.',
      );
    }

    if (!context.mounted) return;
    await showUpdateDialog(context, info);
  }

  /// Tampilkan dialog pembaruan aplikasi.
  static Future<void> showUpdateDialog(BuildContext context, AppUpdateInfo info) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.system_update_rounded, color: Color(0xFF4F46E5), size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pembaruan Tersedia',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                  ),
                  Text(
                    'DDev Hub ${info.tagName} (Terpasang: v$currentVersion)',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF4F46E5)),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Catatan Rilis GitHub:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  info.releaseNotes,
                  maxLines: 8,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF475569), height: 1.45),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString(_dismissedKey, info.uniqueKey);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Nanti Saja', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              await openDownloadUrl(info.downloadUrl);
            },
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Unduh Update'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> openDownloadUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  static bool _isNewerVersion(String latest, String current) {
    final latestParts = latest.split('.').map((e) => int.tryParse(e.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0).toList();
    final currentParts = current.split('.').map((e) => int.tryParse(e.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0).toList();

    final maxLen = latestParts.length > currentParts.length ? latestParts.length : currentParts.length;
    for (int i = 0; i < maxLen; i++) {
      final l = i < latestParts.length ? latestParts[i] : 0;
      final c = i < currentParts.length ? currentParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  static bool _isNewerBuildOnSameTag(String latest, String current, String? assetUpdatedAt) {
    if (latest != current || currentBuildTime.isEmpty || assetUpdatedAt == null) {
      return false;
    }
    try {
      final builtAt = DateTime.parse(currentBuildTime).toUtc();
      final uploadedAt = DateTime.parse(assetUpdatedAt).toUtc();
      // Anggap ada update baru jika APK di GitHub diupload > 15 menit setelah build lokal
      return uploadedAt.difference(builtAt).inMinutes > 15;
    } catch (_) {
      return false;
    }
  }
}
