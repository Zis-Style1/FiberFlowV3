import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/fiber_calculator.dart';
import '../models/fiber_color_result.dart';
import '../data/fiber_colors.dart';

class ManualCountScreen extends StatefulWidget {
  final String cableId;
  final int? initialCore;
  final int coresPerTube;
  final int? totalCores;

  const ManualCountScreen({
    super.key,
    required this.cableId,
    this.initialCore,
    this.coresPerTube = 12,
    this.totalCores,
  });

  @override
  State<ManualCountScreen> createState() => _ManualCountScreenState();
}

class _ManualCountScreenState extends State<ManualCountScreen> {
  late int _n; // ลำดับ core ปัจจุบัน (เริ่ม 1)
  final TextEditingController _jumpCtrl = TextEditingController();

  /// key = ลำดับ core -> 'free' | 'used' | 'fault'
  Map<String, String> _status = {};
  bool _busy = false;

  String get _spKey => 'manual_count_${widget.cableId}';

  @override
  void initState() {
    super.initState();

    // แปลงให้เป็น int ชัดเจน (เลี่ยง num จาก clamp)
    int start = widget.initialCore ?? 1;
    if (start < 1) start = 1;
    if (start > 99999) start = 99999;
    _n = start;

    _jumpCtrl.text = _n.toString();
    _loadLocal();
  }

  @override
  void dispose() {
    _jumpCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_spKey);
    if (raw == null) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      setState(() {
        _n = (map['n'] ?? _n) as int;
        final m = (map['status'] ?? {}) as Map<String, dynamic>;
        _status = m.map((k, v) => MapEntry(k, v.toString()));
        _jumpCtrl.text = _n.toString();
      });
    } catch (_) {}
  }

  Future<void> _saveLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode({
      'n': _n,
      'status': _status,
      'updatedAt': DateTime.now().toIso8601String(),
    });
    await prefs.setString(_spKey, data);
  }

  void _setStateAndPersist(VoidCallback act) {
    setState(act);
    _saveLocal();
  }

  void _next() {
    _setStateAndPersist(() {
      _n += 1;
      if (widget.totalCores != null && _n > widget.totalCores!) {
        _n = widget.totalCores!;
      }
      _jumpCtrl.text = _n.toString();
    });
  }

  void _prev() {
    _setStateAndPersist(() {
      _n -= 1;
      if (_n < 1) _n = 1;
      _jumpCtrl.text = _n.toString();
    });
  }

  void _jump() {
    final v = int.tryParse(_jumpCtrl.text.trim());
    if (v == null || v <= 0) return;
    _setStateAndPersist(() {
      _n = v;
      if (widget.totalCores != null && _n > widget.totalCores!) {
        _n = widget.totalCores!;
      }
    });
  }

  void _mark(String state) {
    _setStateAndPersist(() {
      _status['$_n'] = state; // free/used/fault
    });
  }

  Future<void> _saveToFirestore() async {
    setState(() => _busy = true);
    try {
      final now = DateTime.now();
      final docId = '${now.toIso8601String()}_${_n}';
      final fibers = FirebaseFirestore.instance.collection('fibers');

      await fibers
          .doc(widget.cableId)
          .collection('manual_counts')
          .doc(docId)
          .set({
            'cableId': widget.cableId,
            'currentCore': _n,
            'coresPerTube': widget.coresPerTube,
            'totalCores': widget.totalCores,
            'statusMap': _status,
            'savedAt': Timestamp.now(),
          }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('บันทึกขึ้น Cloud แล้ว')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('บันทึกไม่สำเร็จ: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // คำนวณสี/ท่อของ core ปัจจุบัน
    final FiberColorResult result = FiberCalculator.calculateFiberColor(_n);
    final displayColor = FiberColors.getFlutterColor(
      result.coreNumberInTube - 1,
    );

    final currentState = _status['$_n'] ?? 'free';
    final total = widget.totalCores;

    // 👇 บังคับเป็น double? เพื่อใช้กับ LinearProgressIndicator
    final double? prog =
        (total == null || total <= 0)
            ? null
            : (_n / total).clamp(0.0, 1.0).toDouble();

    return Scaffold(
      appBar: AppBar(
        title: Text('นับ Core: ${widget.cableId}'),
        actions: [
          IconButton(
            tooltip: 'บันทึกขึ้น Cloud',
            onPressed: _busy ? null : _saveToFirestore,
            icon:
                _busy
                    ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : const Icon(Icons.cloud_upload_outlined),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Progress
            if (prog != null) ...[
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(value: prog),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text('$_n / $total'),
                ],
              ),
              const SizedBox(height: 16),
            ],

            // แสดงวงกลมสีใหญ่ + ข้อมูล tube/core
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: displayColor,
                        border:
                            displayColor == Colors.white
                                ? Border.all(color: Colors.grey, width: 1)
                                : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$_n',
                        style: TextStyle(
                          color:
                              displayColor == Colors.black
                                  ? Colors.white
                                  : Colors.grey.shade900,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tube: ${result.tubeNumber}  (${result.tubeColorName})',
                            style: const TextStyle(fontSize: 16),
                          ),
                          Text(
                            'Core ในท่อ: ${result.coreNumberInTube}  (${result.coreColorName})',
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Chip(
                                label: Text('สถานะ: $currentState'),
                                avatar: CircleAvatar(
                                  backgroundColor:
                                      currentState == 'used'
                                          ? Colors.green
                                          : currentState == 'fault'
                                          ? Colors.red
                                          : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ปุ่ม Mark สถานะ
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Free'),
                  selected: currentState == 'free',
                  onSelected: (_) => _mark('free'),
                ),
                ChoiceChip(
                  label: const Text('Used'),
                  selected: currentState == 'used',
                  onSelected: (_) => _mark('used'),
                  selectedColor: Colors.green.withOpacity(.2),
                  avatar: const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: Colors.green,
                  ),
                ),
                ChoiceChip(
                  label: const Text('Fault'),
                  selected: currentState == 'fault',
                  onSelected: (_) => _mark('fault'),
                  selectedColor: Colors.red.withOpacity(.2),
                  avatar: const Icon(Icons.error, size: 18, color: Colors.red),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ควบคุมไป-กลับ + กระโดดไปเลข
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _prev,
                    icon: const Icon(Icons.chevron_left),
                    label: const Text('ก่อนหน้า'),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: _jumpCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'ไปที่คอร์'),
                    onSubmitted: (_) => _jump(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _next,
                    icon: const Icon(Icons.chevron_right),
                    label: const Text('ถัดไป'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Legend สี
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                children: const [
                  _LegendDot(color: Colors.green, label: 'used'),
                  _LegendDot(color: Colors.red, label: 'fault'),
                  _LegendDot(color: Colors.grey, label: 'free'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
