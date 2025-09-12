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

// 👇 ใหม่
import 'cable_enter_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  final List<Widget> _tabs = const <Widget>[
    HomeScreen(),
    SizedBox(), // Scanner (push แยก)
    CableEnterScreen(), // 👈 NEW: GPS / สาย
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    FirestoreService().ensureUserDoc();
  }

  void _onItemTapped(int index) async {
    if (index == 1) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ScannerScreen()),
      );
      // ใช้ result ไปเติม Cable ID ต่อได้ในอนาคต
      return;
    }
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);

    return Scaffold(
      appBar: AppBar(
        title: _getAppBarTitle(_selectedIndex),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black),
        actionsIconTheme: const IconThemeData(color: Colors.black),
        actions: [
          FutureBuilder<String?>(
            future: fetchCurrentUserRole(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const SizedBox(width: 4, height: 4);
              }
              if (snap.data == 'admin') {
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
      body: IndexedStack(index: _selectedIndex, children: _tabs),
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
        return const Text('จัดการสาย/วัดระยะ (GPS)');
      case 3:
        return const Text('โปรไฟล์');
      default:
        return const Text('');
    }
  }
}
