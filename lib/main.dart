import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'screens/auth_gate_screen.dart';
import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );
  runApp(const AmrFcApp());
}

class AmrFcApp extends StatefulWidget {
  const AmrFcApp({super.key});

  @override
  State<AmrFcApp> createState() => _AmrFcAppState();
}

class _AmrFcAppState extends State<AmrFcApp> {
  bool _isDark = true;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تكتيك FC — Amr FC',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: StreamBuilder<AuthState>(
        stream: Supabase.instance.client.auth.onAuthStateChange,
        builder: (context, snapshot) {
          final session =
              snapshot.data?.session ?? Supabase.instance.client.auth.currentSession;
          if (session == null) {
            return AuthGateScreen(
              isDark: _isDark,
              onToggleTheme: () => setState(() => _isDark = !_isDark),
              onAuthenticated: () => setState(() {}),
            );
          }
          return HomeShell(
            key: ValueKey(session.user.id),
            isDark: _isDark,
            onToggleTheme: () => setState(() => _isDark = !_isDark),
          );
        },
      ),
    );
  }
}
