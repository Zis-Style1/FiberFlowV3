// lib/screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../utils/theme_notifier.dart';
import '../services/firestore_service.dart';
import '../utils/role_helper.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'scanner_screen.dart';
import 'admin_mode_screen.dart';
import 'cable_enter_screen.dart';
// import 'manual_count_screen.dart'; // ❌ เอาออกแล้ว
import 'cable_structure_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  // ค่าเริ่มต้น เปลี่ยนได้จากปุ่มบน AppBar
  String _currentCableId = 'Demo';
  int _coresPerTube = 12;
  int _totalCores = 48; // ยังเก็บไว้ เผื่อหน้าอื่นใช้ (ไม่แสดงในแท็บแล้ว)

  @override
  void initState() {
    super.initState();
    FirestoreService().ensureUserDoc();
  }

  Future<void> _changeCableId() async {
    final ctrl = TextEditingController(text: _currentCableId);
    String? err;

    final newId = await showDialog<String>(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setState) => AlertDialog(
                  title: const Text('ระบุ Cable ID'),
                  content: TextField(
                    controller: ctrl,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'เช่น 0001, A-12, JOB_007',
                      errorText: err,
                    ),
                    onSubmitted: (_) {
                      final v = ctrl.text.trim();
                      final ok = RegExp(r'^[A-Za-z0-9\-_]{1,40}$').hasMatch(v);
                      if (v.isEmpty) {
                        setState(() => err = 'กรุณากรอก Cable ID');
                      } else if (!ok) {
                        setState(
                          () =>
                              err =
                                  'ใช้ได้เฉพาะ A–Z a–z 0–9 - _ และไม่เกิน 40 ตัวอักษร',
                        );
                      } else {
                        Navigator.pop(ctx, v);
                      }
                    },
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('ยกเลิก'),
                    ),
                    FilledButton(
                      onPressed: () {
                        final v = ctrl.text.trim();
                        final ok = RegExp(
                          r'^[A-Za-z0-9\-_]{1,40}$',
                        ).hasMatch(v);
                        if (v.isEmpty) {
                          setState(() => err = 'กรุณากรอก Cable ID');
                        } else if (!ok) {
                          setState(
                            () =>
                                err =
                                    'ใช้ได้เฉพาะ A–Z a–z 0–9 - _ และไม่เกิน 40 ตัวอักษร',
                          );
                        } else {
                          Navigator.pop(ctx, v);
                        }
                      },
                      child: const Text('ตกลง'),
                    ),
                  ],
                ),
          ),
    );

    if (!mounted || newId == null || newId.isEmpty) return;

    setState(() {
      _currentCableId = newId;
      // ถ้าต้องการ ดึงค่า structure จาก Firestore มาอัปเดต _coresPerTube / _totalCores ได้ภายหลัง
    });
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);

    // ❗️อย่าใส่ const รอบ CableStructureScreen เพราะต้องอ่าน state ปัจจุบัน
    final tabs = <Widget>[
      const HomeScreen(), // 0
      const ScannerScreen(), // 1
      CableStructureScreen(
        // 2
        cableId: _currentCableId,
        initialCoresPerTube: _coresPerTube,
      ),
      const CableEnterScreen(), // 3 GPS
      const SettingsScreen(), // 4 Profile
    ];

    return Scaffold(
      appBar: AppBar(
        title: _getAppBarTitle(_selectedIndex),
        centerTitle: true,
        actions: [
          // แสดง Cable ปัจจุบัน + ปุ่มเปลี่ยน
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary,
            ),
            onPressed: _changeCableId,
            icon: const Icon(Icons.cable),
            label: Text(_currentCableId),
          ),

          // ปุ่มโหมดแอดมิน (เฉพาะ role = admin)
          FutureBuilder<String?>(
            future: fetchCurrentUserRole(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const SizedBox(width: 4, height: 4);
              }
              if (snap.hasData && snap.data == 'admin') {
                return IconButton(
                  tooltip: 'โหมดแอดมิน',
                  icon: const Icon(Icons.admin_panel_settings),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminModeScreen(),
                      ),
                    );
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),

          IconButton(
            tooltip: "สลับธีม",
            icon: Icon(
              themeNotifier.themeMode == ThemeMode.dark
                  ? Icons.dark_mode
                  : Icons.light_mode,
            ),
            onPressed: () => themeNotifier.toggleTheme(),
          ),
        ],
      ),

      body: IndexedStack(index: _selectedIndex, children: tabs),

      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'หน้าแรก',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'สแกน',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.tune),
            label: 'โครงสร้างสาย',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.straighten), label: 'GPS'),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'ฉัน',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
      ),
    );
  }

  Widget _getAppBarTitle(int index) {
    switch (index) {
      case 0:
        return const Text('เครื่องมือคำนวณ Fiber Core');
      case 1:
        return const Text('สแกน QR Code');
      case 2:
        return const Text('กำหนดโครงสร้างสาย');
      case 3:
        return const Text('จัดการสาย/วัดระยะ (GPS)');
      case 4:
        return const Text('โปรไฟล์');
      default:
        return const Text('');
    }
  }
}
