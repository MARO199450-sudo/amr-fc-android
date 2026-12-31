import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/fifa_models.dart';
import '../services/supabase_service.dart';

class AuthClubSheet extends StatefulWidget {
  const AuthClubSheet({
    super.key,
    required this.activeClubId,
    required this.onClubChanged,
  });

  final String activeClubId;
  final Future<void> Function(String clubId) onClubChanged;

  @override
  State<AuthClubSheet> createState() => _AuthClubSheetState();
}

class _AuthClubSheetState extends State<AuthClubSheet> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  late final TextEditingController _clubCtrl;

  bool _isSignUp = false;
  bool _busy = false;
  String? _error;
  List<CloudClub> _clubs = [];

  @override
  void initState() {
    super.initState();
    _clubCtrl = TextEditingController(text: widget.activeClubId);
    _loadClubs();
  }

  Future<void> _loadClubs() async {
    try {
      final list = await SupabaseService.instance.fetchAvailableClubs();
      if (mounted) setState(() => _clubs = list);
    } catch (_) {}
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _clubCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_isSignUp) {
        await SupabaseService.instance.signUpWithEmail(
          _emailCtrl.text,
          _passCtrl.text,
          displayName: _nameCtrl.text,
        );
      } else {
        await SupabaseService.instance.signInWithEmail(
          _emailCtrl.text,
          _passCtrl.text,
        );
      }
      await widget.onClubChanged(_clubCtrl.text.trim());
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _switchClub() async {
    final target = _clubCtrl.text.trim();
    if (target.length < 2) {
      setState(() => _error = 'معرّف النادي يجب أن يكون حرفين على الأقل.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onClubChanged(target);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = SupabaseService.instance;
    final user = svc.currentUser;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'المزامنة السحابية — Supabase',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _clubCtrl,
              decoration: InputDecoration(
                labelText: 'معرّف النادي المشترك (Club ID)',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _clubCtrl.text));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم نسخ معرّف النادي')),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: _busy ? null : _switchClub,
              icon: const Icon(Icons.sync_rounded),
              label: const Text('تبديل / الانضمام للنادي'),
            ),
            if (_clubs.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'النوادي المتاحة:',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in _clubs)
                    ActionChip(
                      avatar: Icon(
                        c.ownerId == user?.id ? Icons.star_rounded : Icons.groups_rounded,
                        size: 16,
                      ),
                      label: Text('${c.name} (${c.id})'),
                      onPressed: _busy
                          ? null
                          : () async {
                              _clubCtrl.text = c.id;
                              await _switchClub();
                            },
                    ),
                ],
              ),
            ],
            const Divider(height: 28),
            if (user != null) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(Icons.person_rounded)),
                title: Text(svc.currentDisplayName),
                subtitle: Text(user.email ?? user.id),
                trailing: TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () async {
                          Navigator.pop(context);
                          await svc.signOut();
                        },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('خروج'),
                ),
              ),
            ] else ...[
              Text(
                _isSignUp
                    ? 'إنشاء حساب جديد لحفظ ومزامنة الكروت والتشكيلات'
                    : 'تسجيل الدخول لحفظ ومزامنة الكروت والتشكيلات',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (_isSignUp) ...[
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'الاسم الظاهر'),
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'البريد الإلكتروني'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'كلمة المرور'),
              ),
              const SizedBox(height: 12),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                  ),
                ),
              FilledButton(
                onPressed: _busy ? null : _submitAuth,
                child: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isSignUp ? 'إنشاء حساب' : 'تسجيل الدخول'),
              ),
              TextButton(
                onPressed: () => setState(() => _isSignUp = !_isSignUp),
                child: Text(_isSignUp ? 'لديك حساب؟ سجّل دخول' : 'مستخدم جديد؟ أنشئ حساب'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
