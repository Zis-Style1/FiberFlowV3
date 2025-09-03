import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/theme_notifier.dart';
import 'home_screen.dart'; // หน้าคำนวณ
import 'settings_screen.dart'; // หน้าโปรไฟล์
import 'scanner_screen.dart'; // <--- สำคัญ: ต้องมี import นี้

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  final List<Widget> _widgetOptions = <Widget>[
    const HomeScreen(), // หน้าแรก
    const SizedBox(), // สแกน (เว้นว่างไว้ ไม่ให้โหลดกล้อง)
    const SettingsScreen(), // หน้าโปรไฟล์
  ];

  void _onItemTapped(int index) async {
    if (index == 1) {
      // เปิด ScannerScreen เป็นหน้าต่างใหม่
      final result = await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ScannerScreen()),
      );

      if (result != null) {
        // คุณสามารถใช้งานค่าที่ได้จากการสแกนตรงนี้ เช่น showDialog
        print("QR Result: $result");
      }

      return; // ไม่เปลี่ยน index ในแถบล่าง
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);

    return Scaffold(
      appBar: AppBar(
        title: _getAppBarTitle(_selectedIndex),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              themeNotifier.themeMode == ThemeMode.dark
                  ? Icons.dark_mode
                  : Icons.light_mode,
            ),
            onPressed: () {
              themeNotifier.toggleTheme();
            },
            tooltip: "สลับธีม",
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: _widgetOptions),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'หน้าแรก',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'สแกน',
          ),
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
        return const Text('สแกน QR Code'); // เราไม่แสดงหน้านี้โดยตรง
      case 2:
        return const Text('โปรไฟล์');
      default:
        return const Text('');
    }
  }
}
