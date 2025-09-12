// lib/screens/verify_email_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';
import 'dashboard_screen.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _auth = FirebaseAuth.instance;
  Timer? _poll;
  bool _sending = false;
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  void _startPolling() {
    // รีเฟรชสถานะ emailVerified ทุก 4 วินาที
    _poll = Timer.periodic(const Duration(seconds: 4), (_) async {
      final user = _auth.currentUser;
      if (user == null) return;
      await user.reload();
      if (user.emailVerified) {
        setState(() => _verified = true);
        await FirestoreService().ensureUserDoc(); // sync emailVerified=true
        if (!mounted) return;
        // เข้าหน้า Dashboard
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (_) => false,
        );
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _resend() async {
    final user = _auth.currentUser;
    if (user == null) return;
    setState(() => _sending = true);
    try {
      await user.sendEmailVerification();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ส่งอีเมลยืนยันอีกครั้งแล้ว')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('ส่งอีเมลไม่สำเร็จ: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = _auth.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('ยืนยันอีเมล')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.mark_email_unread_outlined, size: 64),
                const SizedBox(height: 16),
                Text(
                  'เราได้ส่งลิงก์ยืนยันไปที่:\n$email',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'กรุณาเปิดกล่องอีเมลและกดลิงก์ยืนยัน จากนั้นกลับมาที่แอป หน้านี้จะเช็คให้อัตโนมัติ',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _sending ? null : _resend,
                  icon:
                      _sending
                          ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : const Icon(Icons.refresh),
                  label: const Text('ส่งอีเมลยืนยันอีกครั้ง'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (!mounted) return;
                    Navigator.pop(context); // กลับไปหน้า login
                  },
                  child: const Text('เปลี่ยนอีเมล/ออกจากระบบ'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
