// lib/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import '../utils/theme_notifier.dart';
import '../services/firestore_service.dart';
import 'dashboard_screen.dart';
import 'register_screen.dart';
import 'verify_email_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _auth = FirebaseAuth.instance;

  String errorText = "";
  bool rememberMe = false;
  bool _loading = false;

  Future<void> _login() async {
    setState(() {
      errorText = "";
      _loading = true;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        errorText = "กรุณากรอกอีเมลและรหัสผ่าน";
        _loading = false;
      });
      return;
    }

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = cred.user;
      if (user != null) {
        await FirestoreService().ensureUserDoc();
        if (!mounted) return;

        if (!user.emailVerified) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const VerifyEmailScreen()),
          );
          return;
        }
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        if (e.code == 'user-not-found' || e.code == 'wrong-password') {
          errorText = "ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง";
        } else if (e.code == 'invalid-email') {
          errorText = "รูปแบบอีเมลไม่ถูกต้อง";
        } else if (e.code == 'user-disabled') {
          errorText = "บัญชีนี้ถูกปิดการใช้งาน";
        } else if (e.code == 'too-many-requests') {
          errorText = "พยายามมากเกินไป โปรดลองใหม่ภายหลัง";
        } else {
          errorText = "เกิดข้อผิดพลาด: ${e.message}";
        }
      });
    } catch (e) {
      setState(() {
        errorText = "เกิดข้อผิดพลาดที่ไม่คาดคิด: $e";
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => errorText = "กรุณากรอกอีเมลเพื่อรีเซ็ตรหัสผ่าน");
      return;
    }
    try {
      await _auth.setLanguageCode('th'); // ทำให้เมลภาษาไทย
      await _auth.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ส่งอีเมลรีเซ็ตรหัสผ่านแล้ว')),
      );
    } on FirebaseAuthException catch (e) {
      setState(() {
        if (e.code == 'invalid-email') {
          errorText = "รูปแบบอีเมลไม่ถูกต้อง";
        } else if (e.code == 'user-not-found') {
          errorText = "ไม่พบบัญชีอีเมลนี้ในระบบ";
        } else {
          errorText = "รีเซ็ตรหัสผ่านไม่สำเร็จ: ${e.message}";
        }
      });
    } catch (e) {
      setState(() => errorText = "เกิดข้อผิดพลาดที่ไม่คาดคิด: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("เข้าสู่ระบบ"),
        actions: [
          IconButton(
            icon: Icon(
              themeNotifier.themeMode == ThemeMode.dark
                  ? Icons.dark_mode
                  : Icons.light_mode,
            ),
            onPressed: () => themeNotifier.toggleTheme(),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Image.asset('assets/images/logofiberflow.png', height: 120),
              const SizedBox(height: 32),

              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: "อีเมล",
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "รหัสผ่าน",
                  prefixIcon: const Icon(Icons.lock),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Checkbox(
                    value: rememberMe,
                    onChanged:
                        (value) => setState(() => rememberMe = value ?? false),
                  ),
                  const Text("จำฉันไว้"),
                  const Spacer(),
                  TextButton(
                    onPressed: _resetPassword,
                    child: const Text("ลืมรหัสผ่าน?"),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child:
                      _loading
                          ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : const Text(
                            "เข้าสู่ระบบ",
                            style: TextStyle(fontSize: 18),
                          ),
                ),
              ),

              const SizedBox(height: 12),
              if (errorText.isNotEmpty)
                Text(errorText, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("ยังไม่มีบัญชี?"),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
                      );
                    },
                    child: const Text("สมัครสมาชิก"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
