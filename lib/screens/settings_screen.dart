import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // สำหรับฟังก์ชันออกจากระบบ

import 'package:fiber_flow/screens/login_screen.dart'; // สำหรับนำทางไปหน้า Login หลังออกจากระบบ
import 'package:fiber_flow/screens/scanner_screen.dart'; // สำหรับหน้าสแกน

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // ลบ: ไม่จำเป็นต้องใช้ themeNotifier ในหน้านี้แล้ว เพราะจะไม่มี Switch โหมดมืด
    // final themeNotifier = Provider.of<ThemeNotifier>(context);
    // final isDarkMode = themeNotifier.themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('โปรไฟล์'),
      ), // เปลี่ยนชื่อ AppBar เป็น 'โปรไฟล์'
      body: SingleChildScrollView(
        // ใช้ SingleChildScrollView เพื่อให้เนื้อหาสามารถเลื่อนได้
        child: Column(
          children: [
            // ส่วนแสดงข้อมูลโปรไฟล์ด้านบน (ที่เหมือนในรูป IMG_1556.jpeg)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 40,
                    // คุณสามารถเปลี่ยนเป็น NetworkImage หรือแสดงรูปโปรไฟล์ผู้ใช้จริงได้ที่นี่
                    // ถ้ายังไม่มีรูป ให้ใช้ placeholder หรือ Icons.person
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.primary.withOpacity(0.1),
                    child: Icon(
                      Icons.person,
                      size: 50,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // สามารถดึงชื่อผู้ใช้จาก FirebaseAuth ได้
                      Text(
                        FirebaseAuth.instance.currentUser?.displayName ??
                            '.....................', // ชื่อผู้ใช้
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ดูโปรไฟล์', // ลิงก์ไปหน้าโปรไฟล์เต็ม
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Divider(indent: 16, endIndent: 16, height: 32), // เส้นแบ่ง
            // ลบ: ListTile สำหรับ "โหมดมืด" ออกจากหน้านี้แล้ว (ตามที่คุณต้องการ)

            // --- ส่วนรายการเมนูที่วงกลมสีเหลืองในรูป IMG_1556.jpeg และ image_7a0dc7.png ---
            _buildSettingsMenuItem(
              context,
              icon: Icons.emoji_events, // ไอคอนสำหรับ กิจกรรม
              title: 'กิจกรรม',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('หน้ากิจกรรม (เร็วๆ นี้)')),
                );
              },
            ),
            _buildSettingsMenuItem(
              context,
              icon:
                  Icons
                      .bookmark_border, // ไอคอนสำหรับ รายการที่ถูกใจและรายการโปรด
              title: 'รายการที่ถูกใจและรายการโปรด',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'หน้ารายการที่ถูกใจและรายการโปรด (เร็วๆ นี้)',
                    ),
                  ),
                );
              },
            ),
            _buildSettingsMenuItem(
              context,
              icon: Icons.history, // ไอคอนสำหรับ ดูประวัติ
              title: 'ดูประวัติ',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('หน้าดูประวัติ (เร็วๆ นี้)')),
                );
              },
            ),
            _buildSettingsMenuItem(
              context,
              icon: Icons.help_outline, // ไอคอนสำหรับ ศูนย์ช่วยเหลือ
              title: 'ศูนย์ช่วยเหลือ',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('หน้าศูนย์ช่วยเหลือ (เร็วๆ นี้)'),
                  ),
                );
              },
            ),
            _buildSettingsMenuItem(
              context,
              icon: Icons.qr_code_scanner, // ไอคอนสำหรับ สแกน
              title: 'สแกน',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ScannerScreen(),
                  ),
                );
              },
            ),

            // --- สิ้นสุดส่วนรายการเมนู ---
            const SizedBox(
              height: 40,
            ), // เพิ่มพื้นที่ว่างด้านล่างก่อนปุ่ม Logout เพื่อดันไปด้านล่าง
            // ปุ่มออกจากระบบ (ที่ต้องการให้สอดคล้องกับธีมแต่เป็นไอคอนคนละแบบ)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: OutlinedButton.icon(
                // ใช้ OutlinedButton.icon เพื่อให้มีสไตล์ที่แตกต่าง
                icon: const Icon(Icons.logout), // ไอคอนออกจากระบบ
                label: const Text(
                  'ออกจากระบบ',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                onPressed: () async {
                  await FirebaseAuth.instance
                      .signOut(); // สั่งให้ออกจากระบบ Firebase
                  if (context.mounted) {
                    // ตรวจสอบว่า Widget ยังคงอยู่บน Widget tree ก่อนนำทาง
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                      (Route<dynamic> route) =>
                          false, // ลบทุก Route ที่อยู่ใน Stack ก่อนหน้าออกไป
                    );
                  }
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(
                    50,
                  ), // ทำให้ปุ่มมีความกว้างเต็ม
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                  ), // ใช้สีหลักของธีมสำหรับขอบ
                  foregroundColor:
                      Theme.of(context)
                          .colorScheme
                          .primary, // ใช้สีหลักของธีมสำหรับข้อความและไอคอน
                ),
              ),
            ),
            const SizedBox(height: 20), // เพิ่มพื้นที่ว่างที่ด้านล่างสุด
          ],
        ),
      ),
    );
  }

  // Helper method เพื่อสร้าง ListTile สำหรับเมนูตามรูปแบบในรูป
  Widget _buildSettingsMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Card(
      // ใช้ Card เพื่อให้มีกรอบและเงาเหมือนในรูป
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2, // เพิ่มเงาเล็กน้อย
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ), // ขอบโค้งมน
      child: ListTile(
        leading: Icon(
          icon,
          color: Theme.of(context).colorScheme.primary,
        ), // ไอคอนสีตามธีมหลัก
        title: Text(
          title,
          style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 18), // ลูกศรชี้ขวา
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 8,
        ), // Padding ด้านใน
      ),
    );
  }
}
