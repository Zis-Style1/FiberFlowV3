import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart'; // <--- เพิ่ม import นี้
import 'package:provider/provider.dart';
import 'package:fiber_flow/firebase_options.dart';
import 'package:fiber_flow/screens/login_screen.dart';
import 'package:fiber_flow/screens/dashboard_screen.dart'; // <--- เพิ่ม import นี้
import 'package:fiber_flow/utils/theme_notifier.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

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
    final themeNotifier = Provider.of<ThemeNotifier>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'fiber_flow',
      theme: ThemeData.light(
        useMaterial3: true,
      ), // แนะนำให้เพิ่ม useMaterial3: true
      darkTheme: ThemeData.dark(
        useMaterial3: true,
      ), // แนะนำให้เพิ่ม useMaterial3: true
      themeMode: themeNotifier.themeMode,
      // Home Widget จะตรวจสอบสถานะการล็อกอิน
      home: StreamBuilder<User?>(
        // <--- สำคัญ: ใช้ StreamBuilder เพื่อฟังสถานะการล็อกอินของ Firebase
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // หากอยู่ในสถานะรอการเชื่อมต่อ หรือกำลังตรวจสอบ
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const CircularProgressIndicatorScreen(); // แสดงหน้าจอโหลดชั่วคราว
          }
          // หากมีข้อมูลผู้ใช้ (ล็อกอินอยู่แล้ว)
          if (snapshot.hasData) {
            return const DashboardScreen(); // ไปยัง DashboardScreen ทันที
          }
          // หากไม่มีข้อมูลผู้ใช้ (ยังไม่ล็อกอิน)
          return const LoginScreen(); // ไปยัง LoginScreen
        },
      ),
    );
  }
}

// สร้าง SplashScreen ง่ายๆ สำหรับตอนโหลด/ตรวจสอบสถานะ Firebase
class CircularProgressIndicatorScreen extends StatelessWidget {
  const CircularProgressIndicatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // สามารถใส่ Logo หรือ UI อื่นๆ ได้ที่นี่
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(), // แสดงวงกลมโหลด
      ),
    );
  }
}

// ลบ class LogoSplashScreen เดิมออก หรือปรับเปลี่ยนเป็นหน้าต้อนรับจริงๆ (ไม่ใช่หน้าล็อกอิน)
// หากคุณต้องการให้มี LogoSplashScreen ที่มีปุ่ม "เข้าสู่ระบบ" ก่อนเสมอ
// คุณจะต้องย้าย StreamBuilder ไปอยู่ใน LogoSplashScreen และจัดการการนำทางด้วยตัวเอง
// แต่สำหรับ Auto-Login วิธีการใน FiberFlow คือวิธีมาตรฐานและดีที่สุด
/*
class LogoSplashScreen extends StatelessWidget {
  const LogoSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDarkMode = themeNotifier.themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Fiber Flow"),
        actions: [
          IconButton(
            icon: Icon(isDarkMode ? Icons.wb_sunny : Icons.nightlight_round),
            onPressed: () {
              themeNotifier.toggleTheme();
            },
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/logofiberflow.png', width: 200),
            const SizedBox(height: 30),
            // ปุ่มนี้จะถูกเรียกใช้เมื่อ Firebase ตรวจสอบแล้วว่ายังไม่มีการล็อกอิน
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              },
              child: const Text('เข้าสู่ระบบ'),
            ),
          ],
        ),
      ),
    );
  }
}
*/
