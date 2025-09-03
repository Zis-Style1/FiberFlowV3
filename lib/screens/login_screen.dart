// lib/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../utils/theme_notifier.dart';
import 'dashboard_screen.dart'; // <--- เปลี่ยนมา import หน้า DashboardScreen
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String errorText = "";
  bool rememberMe = false;

  Future<void> login() async {
    setState(() {
      errorText = "";
    });
    try {
      await _auth.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      if (mounted) {
        // เปลี่ยนจุดนำทางหลังจากล็อกอินสำเร็จ ไปยัง DashboardScreen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const DashboardScreen(),
          ), // <--- เปลี่ยนตรงนี้
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        if (e.code == 'user-not-found' || e.code == 'wrong-password') {
          errorText = "ชื่อผู้ใช้หรือรหัสผ่านไม่ถูกต้อง";
        } else if (e.code == 'invalid-email') {
          errorText = "รูปแบบอีเมลไม่ถูกต้อง";
        } else {
          errorText = "เกิดข้อผิดพลาด: ${e.message}";
        }
      });
    } catch (e) {
      setState(() {
        errorText = "เกิดข้อผิดพลาดที่ไม่คาดคิด: $e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Note: ปุ่มสลับธีมถูกย้ายไปที่ DashboardScreen แล้ว
    // แต่ถ้าคุณอยากให้ LoginScreen มีปุ่มสลับธีมนี้อยู่ด้วย ก็เก็บโค้ดนี้ไว้ได้
    final themeNotifier = Provider.of<ThemeNotifier>(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("เข้าสู่ระบบ"),
        actions: [
          // ปุ่มสลับโหมดธีม (ยังคงไว้ใน LoginScreen ตามรูปแบบเดิมของคุณ)
          IconButton(
            icon: Icon(
              themeNotifier.themeMode == ThemeMode.dark
                  ? Icons.dark_mode
                  : Icons.light_mode,
            ),
            onPressed: () {
              themeNotifier.toggleTheme(); // เรียก toggle
            },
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
                decoration: InputDecoration(
                  labelText: "อีเมล",
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
                keyboardType: TextInputType.emailAddress,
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
                    onChanged: (value) {
                      setState(() {
                        rememberMe = value ?? false;
                      });
                    },
                  ),
                  const Text("จำฉันไว้"),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      // TODO: ฟังก์ชันรีเซ็ตรหัสผ่าน
                    },
                    child: const Text("ลืมรหัสผ่าน?"),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: login,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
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
                          builder: (context) => const RegisterScreen(),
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
