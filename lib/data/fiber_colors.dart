// lib/data/fiber_colors.dart
import 'package:flutter/material.dart';

class FiberColors {
  static const List<String> names = [
    'น้ำเงิน', // 1
    'ส้ม', // 2
    'เขียว', // 3
    'น้ำตาล', // 4
    'เทา', // 5
    'ขาว', // 6
    'แดง', // 7
    'ดำ', // 8
    'เหลือง', // 9
    'ม่วง', // 10
    'ชมพู', // 11
    'ฟ้าอ่อน', // 12 (หรือ 'ฟ้าใส' ตามที่คุณใช้)
  ];

  // Map สำหรับสีของ Flutter เพื่อใช้ใน UI (ตรงกับลำดับข้างบน)
  static const List<Color> flutterColors = [
    Colors.blue,
    Colors.orange,
    Colors.green,
    Colors.brown,
    Colors.grey,
    Colors.white, // อาจจะต้องปรับให้เห็นชัดเจนบนพื้นหลังขาว
    Colors.red,
    Colors.black, // อาจจะต้องปรับให้เห็นชัดเจนบนพื้นหลังดำ
    Colors.yellow,
    Colors.purple,
    Colors.pink,
    Colors.cyan,
  ];

  // เพิ่มเมธอดเพื่อดึงชื่อสีตาม index (ถ้าต้องการใช้แยก)
  static String getName(int index) {
    // ใช้ modulo เพื่อวนลูปสีในกรณีที่ index เกิน 12
    return names[index % names.length];
  }

  // เพิ่มเมธอดเพื่อดึง Flutter Color ตาม index
  static Color getFlutterColor(int index) {
    return flutterColors[index % flutterColors.length];
  }
}
