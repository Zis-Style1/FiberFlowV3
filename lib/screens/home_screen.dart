// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
// import 'package:provider/provider.dart'; // ไม่จำเป็นต้อง import ถ้าปุ่มสลับธีมไม่อยู่ที่นี่แล้ว
// import 'package:fiber_flow/utils/theme_notifier.dart'; // ไม่จำเป็นต้อง import ถ้าปุ่มสลับธีมไม่อยู่ที่นี่แล้ว

import '../data/fiber_colors.dart';
import '../models/fiber_color_result.dart';
import '../utils/fiber_calculator.dart';
// import 'scanner_screen.dart'; // ไม่จำเป็นต้อง import แล้ว เพราะ ScannerScreen ถูกเรียกจาก DashboardScreen

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _controller = TextEditingController(text: '12');
  final ScrollController _scrollController = ScrollController();

  int _displayCores = 12;
  String? _errorText;
  // ตัวแปรนี้จะไม่ได้ใช้งานใน HomeScreen อีกต่อไป หากการสแกนไปอยู่ที่ ScannerScreen โดยตรง

  void _updateDisplayCores(String value) {
    if (value.isEmpty) {
      setState(() {
        _errorText = "กรุณากรอกจำนวน Core";
        _displayCores = 0;
      });
    } else {
      final number = int.tryParse(value);
      if (number == null) {
        setState(() {
          _errorText = "ใส่ได้เฉพาะตัวเลขเท่านั้น";
          _displayCores = 0;
        });
      } else if (number < 1) {
        setState(() {
          _errorText = "จำนวน Core ต้องมากกว่า 0";
          _displayCores = 0;
        });
      } else if (number > 2000) {
        setState(() {
          _errorText = "แนะนำไม่เกิน 2000 Core เพื่อประสิทธิภาพที่ดี";
          _displayCores = 2000;
        });
      } else {
        setState(() {
          _errorText = null;
          _displayCores = number;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          // เลื่อน ScrollView ไปยังตำแหน่งที่เกี่ยวข้อง
          // ปรับความสูงของแต่ละ ListTile ให้ถูกต้อง (72.0)
          final targetIndex = number - 1;
          final position =
              targetIndex *
              72.0; // 72.0 คือความสูงโดยประมาณของแต่ละ ListTile + margin
          if (_scrollController.hasClients) {
            // ตรวจสอบว่า ScrollController มี Client ก่อนใช้งาน
            _scrollController.animateTo(
              position,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOut,
            );
          }
        });
      }
    }
  }

  // ฟังก์ชัน _scanQRCode ถูกลบออกไปจาก HomeScreen แล้ว
  // เนื่องจากปุ่มสแกนและ ScannerScreen ถูกย้ายไปจัดการที่ DashboardScreen โดยตรง

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ลบ AppBar ออกทั้งหมด หรือทำให้ว่างเปล่า ตามที่คุณต้องการ
      appBar: AppBar(
        title: const Text(''), // ลบข้อความออก
        centerTitle: true,
        automaticallyImplyLeading: false, // ลบปุ่ม back อัตโนมัติ (ถ้ามี)
        actions: [], // ลบปุ่ม actions ทั้งหมด (รวมถึงปุ่มสแกนและปุ่มสลับธีม)
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text("จำนวน Core: ", style: TextStyle(fontSize: 16)),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (value) {
                      _updateDisplayCores(value);
                      setState(() {});
                    },
                    decoration: InputDecoration(
                      hintText: "เช่น 24, 48, 96...",
                      border: const OutlineInputBorder(),
                      errorText: _errorText,
                      suffixIcon:
                          _controller.text.isNotEmpty && _errorText == null
                              ? IconButton(
                                icon: const Icon(Icons.clear, size: 20),
                                onPressed: () {
                                  _controller.clear();
                                  _updateDisplayCores('');
                                },
                              )
                              : null,
                    ),
                  ),
                ),
              ],
            ),
            // ส่วนนี้จะถูกลบออกไป เพราะ _scannedCode ไม่ได้มาจาก ScannerScreen ที่นี่แล้ว
            // if (_scannedCode != null) ...[
            //   const SizedBox(height: 10),
            //   Text(
            //     'QR ที่สแกนได้: $_scannedCode',
            //     style: const TextStyle(
            //       color: Colors.green,
            //       fontSize: 14,
            //       fontWeight: FontWeight.bold,
            //     ),
            //   ),
            // ],
            if (_errorText == null && _displayCores > 0) ...[
              const SizedBox(height: 20),
              const Text(
                "รายการ Core และสี",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  itemCount: _displayCores,
                  itemBuilder: (context, index) {
                    final coreSequenceNumber = index + 1;
                    FiberColorResult result;
                    try {
                      result = FiberCalculator.calculateFiberColor(
                        coreSequenceNumber,
                      );
                    } catch (e) {
                      return ListTile(
                        title: Text("Core ที่ $coreSequenceNumber"),
                        subtitle: Text("เกิดข้อผิดพลาด: ${e.toString()}"),
                        tileColor: Colors.red.shade50,
                      );
                    }

                    final displayColor = FiberColors.getFlutterColor(
                      result.coreNumberInTube - 1,
                    );
                    Color textColor = Colors.black;

                    if (displayColor == Colors.black) {
                      textColor = Colors.white;
                    } else if (displayColor == Colors.white) {
                      textColor = Colors.grey.shade800;
                    } else if (displayColor == Colors.yellow ||
                        displayColor == Colors.cyan ||
                        displayColor == Colors.pink) {
                      textColor = Colors.grey.shade800;
                    }

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: displayColor,
                            border:
                                displayColor == Colors.white
                                    ? Border.all(color: Colors.grey, width: 1.0)
                                    : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            coreSequenceNumber.toString(),
                            style: TextStyle(
                              color: textColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text("Core ที่ $coreSequenceNumber"),
                        subtitle: Text(
                          "Tube: ${result.tubeColorName} (ท่อ ${result.tubeNumber}) | Core: ${result.coreColorName} (สี ${result.coreNumberInTube})",
                          style: const TextStyle(fontSize: 13),
                        ),
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'คุณคลิกที่ Core ที่ $coreSequenceNumber',
                              ),
                              duration: const Duration(milliseconds: 800),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ] else if (_errorText != null) ...[
              const SizedBox(height: 20),
              Text(
                _errorText!,
                style: const TextStyle(color: Colors.red, fontSize: 16),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
