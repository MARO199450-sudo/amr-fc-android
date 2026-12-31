import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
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

  static DateTime? _lastCheck;
  static bool _dialogShowing = false;

  static Future<AppUpdateInfo?> checkForUpdate({bool force = false}) async {
    final now = DateTime.now();
    if (!force &&
        _lastCheck != null &&
        now.difference(_lastCheck!) < const Duration(minutes: 2)) {
      return null;
    }
    _lastCheck = now;

    try {
      final info = await PackageInfo.fromPlatform();
      final localBuild = int.tryParse(info.buildNumber) ?? 0;

      final res = await http
          .get(Uri.parse(_versionJsonUrl))
          .timeout(const Duration(seconds: 10));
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
    if (_dialogShowing) return;
    final update = await checkForUpdate(force: force);
    if (update == null || !context.mounted) return;

    _dialogShowing = true;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _InAppUpdateDialog(update: update),
      );
    } finally {
      _dialogShowing = false;
    }
  }
}

class _InAppUpdateDialog extends StatefulWidget {
  const _InAppUpdateDialog({required this.update});
  final AppUpdateInfo update;

  @override
  State<_InAppUpdateDialog> createState() => _InAppUpdateDialogState();
}

class _InAppUpdateDialogState extends State<_InAppUpdateDialog> {
  bool _downloading = false;
  double? _progress; // 0..1
  String? _status;
  String? _error;

  Future<void> _downloadAndInstall() async {
    setState(() {
      _downloading = true;
      _progress = 0;
      _error = null;
      _status = 'جاري التحميل...';
    });

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(widget.update.apkUrl));
      final response =
          await client.send(request).timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final total = response.contentLength ?? 0;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/amr-fc-update-${widget.update.buildNumber}.apk');
      if (await file.exists()) await file.delete();

      final sink = file.openWrite();
      var received = 0;

      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (mounted && total > 0) {
          setState(() {
            _progress = (received / total).clamp(0.0, 1.0);
            final mbDone = (received / (1024 * 1024)).toStringAsFixed(1);
            final mbAll = (total / (1024 * 1024)).toStringAsFixed(1);
            _status = '$mbDone / $mbAll MB';
          });
        }
      }
      await sink.flush();
      await sink.close();

      if (mounted) setState(() => _status = 'جاري فتح المثبّت...');
      final openRes = await OpenFilex.open(
        file.path,
        type: 'application/vnd.android.package-archive',
      );
      if (openRes.type != ResultType.done) {
        throw Exception(openRes.message);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _downloading = false;
          _error = 'تعذر التثبيت المباشر: $e';
        });
      }
    } finally {
      client.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = _progress != null ? '${(_progress! * 100).round()}%' : '';
    return AlertDialog(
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
            'الإصدار ${widget.update.versionName}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(widget.update.notes, style: const TextStyle(fontSize: 13)),
          if (_downloading) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(value: _progress),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_status ?? '', style: const TextStyle(fontSize: 12)),
                Text(pct, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              ],
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
          ],
        ],
      ),
      actions: [
        if (!_downloading)
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('لاحقاً'),
          ),
        if (_error != null)
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await launchUrl(
                Uri.parse(widget.update.apkUrl),
                mode: LaunchMode.externalApplication,
              );
            },
            child: const Text('فتح في المتصفح'),
          ),
        FilledButton.icon(
          onPressed: _downloading ? null : _downloadAndInstall,
          icon: const Icon(Icons.download_rounded, size: 18),
          label: Text(_downloading ? 'جاري التحميل...' : 'تحديث الآن'),
        ),
      ],
    );
  }
}
