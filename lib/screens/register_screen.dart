import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // <<< เพิ่ม import นี้
import 'home_screen.dart'; // ตรวจสอบ Path ให้ถูกต้อง

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _emailController =
      TextEditingController(); // <<< เปลี่ยนเป็น _emailController
  final TextEditingController _passwordController =
      TextEditingController(); // <<< เปลี่ยนเป็น _passwordController
  final TextEditingController _confirmController = TextEditingController();
  final FirebaseAuth _auth =
      FirebaseAuth.instance; // <<< เพิ่ม FirebaseAuth instance

  String errorText = "";

  // ฟังก์ชันสำหรับสมัครสมาชิกด้วย Firebase Authentication
  Future<void> register() async {
    // <<< เปลี่ยนเป็น async
    setState(() {
      errorText = ""; // ล้าง error เก่า
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    if (email.isEmpty || password.isEmpty || confirm.isEmpty) {
      setState(() {
        errorText = "กรุณากรอกข้อมูลให้ครบถ้วน";
      });
      return; // ออกจากฟังก์ชันถ้าข้อมูลไม่ครบ
    }

    if (password != confirm) {
      setState(() {
        errorText = "รหัสผ่านไม่ตรงกัน";
      });
      return; // ออกจากฟังก์ชันถ้ารหัสผ่านไม่ตรงกัน
    }

    try {
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      // หาก Register สำเร็จ ไปยัง HomeScreen
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      // จัดการ Error ที่มาจาก Firebase
      setState(() {
        if (e.code == 'weak-password') {
          errorText = 'รหัสผ่านต้องมีความยาวอย่างน้อย 6 ตัวอักษร';
        } else if (e.code == 'email-already-in-use') {
          errorText = 'อีเมลนี้ถูกใช้แล้ว';
        } else if (e.code == 'invalid-email') {
          errorText = 'รูปแบบอีเมลไม่ถูกต้อง';
        } else {
          errorText = 'เกิดข้อผิดพลาดในการสมัคร: ${e.message}';
        }
      });
    } catch (e) {
      // จัดการ Error อื่นๆ ที่อาจเกิดขึ้น
      setState(() {
        errorText = 'เกิดข้อผิดพลาดที่ไม่คาดคิด: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // พื้นหลังแบบ gradient
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF4FC3F7), Color(0xFF1976D2)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Card(
              elevation: 8,
              margin: const EdgeInsets.symmetric(horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "สมัครสมาชิก",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueAccent,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller:
                          _emailController, // <<< เปลี่ยนเป็น _emailController
                      decoration: const InputDecoration(
                        prefixIcon: Icon(
                          Icons.email,
                        ), // <<< เปลี่ยนเป็น Icon(Icons.email)
                        labelText: "อีเมล", // <<< เปลี่ยนเป็น "อีเมล"
                        border: OutlineInputBorder(),
                      ),
                      keyboardType:
                          TextInputType.emailAddress, // <<< เพิ่ม keyboardType
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.lock),
                        labelText: "รหัสผ่าน",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _confirmController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.lock_outline),
                        labelText: "ยืนยันรหัสผ่าน",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (errorText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          errorText,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed:
                            register, // เรียกใช้ฟังก์ชัน register ที่เราแก้ไข
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          "สมัครสมาชิก",
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("ย้อนกลับไปหน้าเข้าสู่ระบบ"),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
