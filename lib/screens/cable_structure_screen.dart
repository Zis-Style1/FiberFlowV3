// lib/screens/cable_structure_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'manual_count_screen.dart';

class CableStructureScreen extends StatefulWidget {
  final String cableId;
  final int? initialTubes; // ถ้าเคยมีข้อมูลเดิม
  final int? initialCoresPerTube; // ถ้าเคยมีข้อมูลเดิม

  const CableStructureScreen({
    super.key,
    required this.cableId,
    this.initialTubes,
    this.initialCoresPerTube,
  });

  @override
  State<CableStructureScreen> createState() => _CableStructureScreenState();
}

class _CableStructureScreenState extends State<CableStructureScreen> {
  int tubes = 2; // ดีฟอลต์ สาย 24C = 2×12
  int coresPerTube = 12; // ดีฟอลต์ตามมาตรฐาน
  bool _busy = false;

  String get _spKey => 'structure_${widget.cableId}';

  @override
  void initState() {
    super.initState();

    // ตั้งค่าจาก initial (ถ้ามี) — ใช้ toInt() กัน warning เรื่อง clamp คืนค่าเป็น num
    if (widget.initialTubes != null) {
      tubes = widget.initialTubes!.clamp(1, 999).toInt();
    }
    if (widget.initialCoresPerTube != null) {
      coresPerTube = widget.initialCoresPerTube!.clamp(1, 288).toInt();
    }

    _loadLocal();
    _loadFromCloudOnce();
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_spKey);
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        tubes = (m['tubes'] ?? tubes) as int;
        coresPerTube = (m['coresPerTube'] ?? coresPerTube) as int;
      });
    } catch (_) {
      /* ignore */
    }
  }

  Future<void> _saveLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _spKey,
      jsonEncode({
        'tubes': tubes,
        'coresPerTube': coresPerTube,
        'updatedAt': DateTime.now().toIso8601String(),
      }),
    );
  }

  Future<void> _loadFromCloudOnce() async {
    try {
      final snap =
          await FirebaseFirestore.instance
              .collection('fibers')
              .doc(widget.cableId)
              .get();
      final data = snap.data();
      if (data == null || !mounted) return;
      setState(() {
        tubes = (data['tubes'] ?? tubes) as int;
        coresPerTube = (data['coresPerTube'] ?? coresPerTube) as int;
      });
    } catch (_) {
      /* offline: เงียบ ๆ */
    }
  }

  int get totalCores {
    final t = tubes * coresPerTube;
    return t < 0 ? 0 : t;
  }

  void _applyPreset(int total) {
    // ปรับ tubes ให้ได้ total ใกล้เคียงที่สุด โดยคง coresPerTube ปัจจุบัน
    final calc = (total / coresPerTube).round();
    setState(() => tubes = (calc <= 0 ? 1 : calc));
    _saveLocal();
  }

  void _incTubes() {
    setState(() => tubes += 1);
    _saveLocal();
  }

  void _decTubes() {
    setState(() {
      tubes = (tubes - 1);
      if (tubes < 1) tubes = 1;
    });
    _saveLocal();
  }

  void _incCores() {
    setState(() => coresPerTube += 1);
    _saveLocal();
  }

  void _decCores() {
    setState(() {
      coresPerTube = (coresPerTube - 1);
      if (coresPerTube < 1) coresPerTube = 1;
    });
    _saveLocal();
  }

  Future<void> _saveToCloud() async {
    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance
          .collection('fibers')
          .doc(widget.cableId)
          .set({
            'tubes': tubes,
            'coresPerTube': coresPerTube,
            'totalCores': totalCores,
            'structureUpdatedAt': Timestamp.now(),
          }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('บันทึกโครงสร้างสายขึ้น Cloud แล้ว')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('บันทึกไม่สำเร็จ: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canStart = totalCores > 0 && !_busy;

    return Scaffold(
      appBar: AppBar(title: Text('โครงสร้างสาย: ${widget.cableId}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _RowStepper(
              title: 'จำนวน Tube',
              value: tubes,
              onDec: _busy ? null : _decTubes,
              onInc: _busy ? null : _incTubes,
              trailing: Text('Tube', style: theme.textTheme.bodyMedium),
            ),
            const SizedBox(height: 12),

            _RowStepper(
              title: 'คอร์ต่อ 1 ท่อ (Core/Tube)',
              value: coresPerTube,
              onDec: _busy ? null : _decCores,
              onInc: _busy ? null : _incCores,
              trailing: Text('Core/Tube', style: theme.textTheme.bodyMedium),
            ),
            const SizedBox(height: 16),

            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Preset รวมทั้งหมด',
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: [
                for (final t in [16, 24, 32, 48])
                  OutlinedButton(
                    onPressed: _busy ? null : () => _applyPreset(t),
                    child: Text('$t C'),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            Card(
              child: ListTile(
                leading: const Icon(Icons.cable),
                title: Text('รวมทั้งหมด: $totalCores core'),
                subtitle: Text('= $tubes Tube × $coresPerTube Core/Tube'),
                trailing:
                    _busy
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : IconButton(
                          tooltip: 'บันทึกขึ้น Cloud',
                          icon: const Icon(Icons.cloud_upload_outlined),
                          onPressed: _saveToCloud,
                        ),
              ),
            ),
            const Spacer(),

            FilledButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: const Text('เริ่มนับ Core'),
              onPressed:
                  canStart
                      ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (_) => ManualCountScreen(
                                  cableId: widget.cableId,
                                  totalCores: totalCores,
                                  coresPerTube: coresPerTube,
                                  initialCore: 1,
                                ),
                          ),
                        );
                      }
                      : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RowStepper extends StatelessWidget {
  final String title;
  final int value;
  final VoidCallback? onDec; // อนุญาตให้เป็น null เพื่อ disable ตอน busy
  final VoidCallback? onInc;
  final Widget? trailing;

  const _RowStepper({
    required this.title,
    required this.value,
    required this.onDec,
    required this.onInc,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('ค่าปัจจุบัน: $value', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            IconButton(
              onPressed: onDec,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text('$value', style: theme.textTheme.titleLarge),
            IconButton(
              onPressed: onInc,
              icon: const Icon(Icons.add_circle_outline),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    );
  }
}
