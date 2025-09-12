import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../services/firestore_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  final _picker = ImagePicker();
  final _svc = FirestoreService();

  Future<void> _pickAndUploadAvatar() async {
    try {
      final x = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (x == null) return;
      final url = await _svc.uploadAvatar(fileName: x.name, file: File(x.path));
      await _svc.updateProfile(photoUrl: url);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('อัปเดตรูปโปรไฟล์แล้ว')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('อัปโหลดรูปไม่สำเร็จ: $e')));
    }
  }

  // ... (ฟังก์ชัน _getCalculationCount, _clearMyHistory, _fmtTs เหมือนเดิม)

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('ยังไม่ได้ล็อกอิน')));
    }

    final userDocRef = _db.collection('users').doc(user.uid);

    return Scaffold(
      appBar: AppBar(title: const Text('โปรไฟล์ของฉัน')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: userDocRef.snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data?.data() ?? {};
          final email = data['email'] as String? ?? user.email ?? '-';
          final photoUrl = data['photoUrl'] as String? ?? '';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundImage:
                          photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                      child:
                          photoUrl.isEmpty
                              ? const Icon(Icons.person, size: 48)
                              : null,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _pickAndUploadAvatar,
                      icon: const Icon(Icons.photo),
                      label: const Text('เปลี่ยนรูปโปรไฟล์'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(email, textAlign: TextAlign.center),
              // … (การ์ดข้อมูลอื่น ๆ เหมือนเดิม)
            ],
          );
        },
      ),
    );
  }
}
