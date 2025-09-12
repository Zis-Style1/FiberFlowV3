// lib/services/firestore_service.dart
import 'dart:typed_data';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// บริการกลางสำหรับคุยกับ Firestore/Auth/Storage
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// สะดวกใช้ในหลายฟังก์ชัน
  String? _uid() => _auth.currentUser?.uid;

  // ---------------------------------------------------------------------------
  // USER PROFILE / SESSION
  // ---------------------------------------------------------------------------

  /// สร้าง/อัปเดตเอกสารผู้ใช้ทุกครั้งที่ล็อกอิน/สมัคร
  /// - บันทึก emailVerified ตามสถานะจริงของ FirebaseAuth
  Future<void> ensureUserDoc() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final uid = user.uid;
    final email = user.email ?? '';
    final ref = _db.collection('users').doc(uid);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);

      final base = <String, dynamic>{
        'email': email,
        'emailLower': email.toLowerCase(),
        'emailVerified': user.emailVerified, // 👈 เก็บสถานะยืนยันอีเมล
        'lastLoginAt': FieldValue.serverTimestamp(),
      };

      if (!snap.exists) {
        tx.set(ref, {
          ...base,
          'role': 'user',
          'calcCount': 0,
          'displayName': user.displayName ?? '',
          'phone': user.phoneNumber ?? '',
          'photoUrl': user.photoURL ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        tx.set(ref, {
          ...base,
          // ถ้าไม่มีค่าใหม่ ก็ไม่ไปทับด้วย null — ใช้ FieldValue.delete() เพื่อไม่เปลี่ยนของเดิม
          'displayName': user.displayName ?? FieldValue.delete(),
          'photoUrl': user.photoURL ?? FieldValue.delete(),
        }, SetOptions(merge: true));
      }
    });
  }

  /// สตรีมโปรไฟล์ผู้ใช้ปัจจุบัน
  Stream<DocumentSnapshot<Map<String, dynamic>>> currentUserDocStream() {
    final uid = _uid();
    if (uid == null) return const Stream.empty();
    return _db.collection('users').doc(uid).snapshots();
  }

  /// อัปเดตโปรไฟล์ (Firestore + Auth)
  Future<void> updateProfile({
    String? displayName,
    String? phone,
    String? photoUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('ยังไม่มีผู้ใช้ล็อกอิน');

    final uid = user.uid;

    await _db.collection('users').doc(uid).set({
      if (displayName != null) 'displayName': displayName,
      if (phone != null) 'phone': phone,
      if (photoUrl != null) 'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Sync ไปที่ FirebaseAuth เพื่อให้สะท้อนใน session/app
    if (displayName != null && displayName.isNotEmpty) {
      await user.updateDisplayName(displayName);
    }
    if (photoUrl != null && photoUrl.isNotEmpty) {
      await user.updatePhotoURL(photoUrl);
    }
    await user.reload();
  }

  // ---------------------------------------------------------------------------
  // AVATAR / STORAGE
  // ---------------------------------------------------------------------------

  /// อัปโหลดรูปโปรไฟล์ (รองรับทั้ง Mobile/Web)
  Future<String> uploadAvatar({
    required String fileName,
    File? file, // Mobile
    Uint8List? bytes, // Web/อื่น ๆ
    String contentType = 'image/jpeg',
  }) async {
    final uid = _uid();
    if (uid == null) throw Exception('ยังไม่มีผู้ใช้ล็อกอิน');

    final ref = _storage.ref().child('avatars/$uid/$fileName');

    if (!kIsWeb && file != null) {
      await ref.putFile(file, SettableMetadata(contentType: contentType));
    } else if (bytes != null) {
      await ref.putData(bytes, SettableMetadata(contentType: contentType));
    } else {
      throw Exception('ไม่พบข้อมูลรูปสำหรับอัพโหลด');
    }

    return await ref.getDownloadURL();
  }

  /// ลบรูปจาก URL (ไม่ error ถ้าหาไฟล์ไม่เจอ)
  Future<void> deleteAvatarByUrl(String photoUrl) async {
    if (photoUrl.isEmpty) return;
    try {
      await _storage.refFromURL(photoUrl).delete();
    } catch (_) {
      // เงียบ ๆ ถ้าลบไม่ได้
    }
  }

  // ---------------------------------------------------------------------------
  // ADMIN TOOLS
  // ---------------------------------------------------------------------------

  /// เติมฟิลด์มาตรฐาน/ซ่อมค่าที่ขาดหายให้ users ทั้งระบบ
  Future<int> normalizeUserDocs() async {
    int updated = 0;
    final users = await _db.collection('users').get();

    WriteBatch batch = _db.batch();
    for (final d in users.docs) {
      final data = d.data();
      final email = (data['email'] as String?) ?? '';
      final emailLower = (data['emailLower'] as String?) ?? email.toLowerCase();
      final role = (data['role'] as String?) ?? 'user';
      final calcCount = (data['calcCount'] as int?) ?? 0;
      final emailVerified = (data['emailVerified'] as bool?) ?? false;

      batch.set(d.reference, {
        'emailLower': emailLower,
        'role': role,
        'calcCount': calcCount,
        'emailVerified': emailVerified,
      }, SetOptions(merge: true));

      updated++;

      // commit เป็นช่วงๆ กัน batch ใหญ่เกิน/timeout
      if (updated % 400 == 0) {
        await batch.commit();
        batch = _db.batch();
      }
    }
    await batch.commit();
    return updated;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getAllUsersStream() {
    return _db.collection('users').snapshots();
  }

  /// ค้นหา user ด้วย prefix ของอีเมล (ใช้ฟิลด์ emailLower)
  Stream<QuerySnapshot<Map<String, dynamic>>> searchUsersByEmailPrefix(
    String query,
  ) {
    if (query.isEmpty) return const Stream.empty();
    final q = query.toLowerCase();
    return _db
        .collection('users')
        .where('emailLower', isGreaterThanOrEqualTo: q)
        .where('emailLower', isLessThan: '$q\uf8ff')
        .snapshots();
  }

  /// เปลี่ยน role (ฝั่ง client) — ผลิตจริงควรย้ายไปทำผ่าน Cloud Functions + custom claims
  Future<void> updateUserRole({
    required String userId,
    required String role,
  }) async {
    if (role != 'user' && role != 'admin') {
      throw Exception('role ไม่ถูกต้อง: $role');
    }
    await _db.collection('users').doc(userId).set({
      'role': role,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ---------------------------------------------------------------------------
  // CALCULATIONS (HISTORY)
  // ---------------------------------------------------------------------------

  /// สตรีมประวัติของผู้ใช้ตาม userId (ใช้ในหน้าแอดมิน)
  Stream<QuerySnapshot<Map<String, dynamic>>> getUserCalculationsStream(
    String userId,
  ) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('calculations')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// สตรีมประวัติของ "ผู้ใช้ปัจจุบัน"
  Stream<QuerySnapshot<Map<String, dynamic>>> getUserHistoryStream() {
    final uid = _uid();
    if (uid == null) return const Stream.empty();
    return getUserCalculationsStream(uid);
  }

  /// ลบหนึ่งรายการประวัติ + ลด calcCount (ฝั่ง client)
  /// หมายเหตุ: ใน production แนะนำให้ย้าย logic นี้ไปทำใน Cloud Functions (onDelete)
  Future<void> deleteHistory({
    required String ownerUid,
    required String docId,
  }) async {
    final calcRef = _db
        .collection('users')
        .doc(ownerUid)
        .collection('calculations')
        .doc(docId);
    final userRef = _db.collection('users').doc(ownerUid);

    await _db.runTransaction((tx) async {
      tx.delete(calcRef);
      tx.update(userRef, {'calcCount': FieldValue.increment(-1)});
    });
  }

  /// บันทึกผลการคำนวณ (ฝั่ง client)
  /// หมายเหตุ: แนะนำเสริม Cloud Function onCreate เพื่อกันโกง/ซ้ำ
  Future<void> saveCalculationHistory({
    required int inputValue,
    required String result,
  }) async {
    final uid = _uid();
    final email = _auth.currentUser?.email ?? '';
    if (uid == null) throw Exception('ยังไม่ได้ล็อกอิน');

    final userRef = _db.collection('users').doc(uid);
    final calcRef = userRef.collection('calculations').doc();

    await _db.runTransaction((tx) async {
      tx.set(calcRef, {
        'inputValue': inputValue,
        'result': result,
        'timestamp': FieldValue.serverTimestamp(),
      });
      tx.set(userRef, {
        'email': email,
        'emailLower': email.toLowerCase(),
        'calcCount': FieldValue.increment(1),
        'lastLoginAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }
}
