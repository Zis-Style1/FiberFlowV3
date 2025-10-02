// lib/main.dart
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/verify_email_screen.dart';
import 'utils/theme_notifier.dart';

/// Toggle Emulator/Production
const bool kUseEmulatorsDefault = false;
bool get _useEmulatorsFromDefine {
  const v = String.fromEnvironment('FIREBASE_EMULATOR', defaultValue: '');
  if (v == '1' || v.toLowerCase() == 'true') return true;
  if (v == '0' || v.toLowerCase() == 'false') return false;
  return kUseEmulatorsDefault;
}

Future<void> _connectEmulatorsIfNeeded() async {
  final useEmu = _useEmulatorsFromDefine;
  if (!useEmu) {
    debugPrint('[Firebase] ✅ Using PRODUCTION');
    return;
  }

  final host = (kIsWeb || Platform.isIOS) ? 'localhost' : '10.0.2.2';
  await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  FirebaseStorage.instance.useStorageEmulator(host, 9199);

  // บนเว็บ ปิด persistence เพื่อหลบ warning emulator+persistence
  if (kIsWeb) {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: false,
    );
  }
  debugPrint('[Firebase] 🚧 Using EMULATORS at $host');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await _connectEmulatorsIfNeeded();

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeNotifier(),
      child: const FiberFlow(),
    ),
  );
}

class FiberFlow extends StatelessWidget {
  const FiberFlow({super.key});

  @override
  Widget build(BuildContext context) {
    final themeNotifier = context.watch<ThemeNotifier>();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FiberFlow',
      theme: ThemeData.light(useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      themeMode: themeNotifier.themeMode,
      home: const _Root(), // ✅ ไม่มีการส่ง key แล้ว
    );
  }
}

/// คุมเส้นทางรวม: login → verify → dashboard
class _Root extends StatelessWidget {
  const _Root(); // ✅ ตัด {super.key} ออกไป เพื่อลด warning unused-parameter

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snap.data;
        if (user == null) return const LoginScreen();

        // ถ้ายังไม่ verified ให้ไปหน้า VerifyEmail โดยตรง
        if (!user.emailVerified) {
          return const VerifyEmailScreen();
        }
        return const DashboardScreen();
      },
    );
  }
}
