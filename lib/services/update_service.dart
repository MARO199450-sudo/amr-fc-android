import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.versionName,
    required this.buildNumber,
    required this.apkUrl,
    required this.notes,
  });

  final String versionName;
  final int buildNumber;
  final String apkUrl;
  final String notes;
}

class UpdateService {
  UpdateService._();

  static const String _versionJsonUrl =
      'https://github.com/MARO199450-sudo/amr-fc-android/releases/latest/download/version.json';

  static bool _checkedThisSession = false;

  static Future<AppUpdateInfo?> checkForUpdate({bool force = false}) async {
    if (_checkedThisSession && !force) return null;
    _checkedThisSession = true;

    try {
      final info = await PackageInfo.fromPlatform();
      final localBuild = int.tryParse(info.buildNumber) ?? 0;

      final res = await http
          .get(Uri.parse(_versionJsonUrl))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;

      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data is! Map<String, dynamic>) return null;

      final remoteBuild = (data['buildNumber'] is num)
          ? (data['buildNumber'] as num).toInt()
          : 0;
      final apkUrl = data['apkUrl']?.toString() ?? '';
      if (remoteBuild <= localBuild || apkUrl.isEmpty) return null;

      return AppUpdateInfo(
        versionName: data['versionName']?.toString() ?? '1.0.$remoteBuild',
        buildNumber: remoteBuild,
        apkUrl: apkUrl,
        notes: data['notes']?.toString() ?? 'تحسينات وإصلاحات جديدة.',
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> promptIfAvailable(
    BuildContext context, {
    bool force = false,
  }) async {
    final update = await checkForUpdate(force: force);
    if (update == null || !context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.system_update_rounded, color: Color(0xFF10B981)),
            SizedBox(width: 8),
            Text('تحديث جديد متاح'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'الإصدار ${update.versionName}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              update.notes,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('لاحقاً'),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              final uri = Uri.parse(update.apkUrl);
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('تحميل وتثبيت'),
          ),
        ],
      ),
    );
  }
}
