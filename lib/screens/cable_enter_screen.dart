// lib/screens/cable_enter_screen.dart
import 'package:flutter/material.dart';
import 'cable_detail_screen.dart';

class CableEnterScreen extends StatefulWidget {
  /// ถ้ามีค่าจากการสแกน จะเติมให้อัตโนมัติ
  final String? initialCableId;

  const CableEnterScreen({super.key, this.initialCableId});

  @override
  State<CableEnterScreen> createState() => _CableEnterScreenState();
}

class _CableEnterScreenState extends State<CableEnterScreen> {
  late final TextEditingController _id;
  String? _err;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _id = TextEditingController(text: widget.initialCableId ?? '');
  }

  @override
  void dispose() {
    _id.dispose();
    super.dispose();
  }

  // ตรวจรูปแบบเบื้องต้น: ตัวอักษร/ตัวเลข/ขีด/ขีดล่าง ความยาว 1–40
  String? _validate(String v) {
    if (v.isEmpty) return 'กรุณากรอก Cable ID';
    final ok = RegExp(r'^[A-Za-z0-9\-_]{1,40}$').hasMatch(v);
    if (!ok) return 'ใช้ได้เฉพาะ A–Z a–z 0–9 - _ และไม่เกิน 40 ตัวอักษร';
    return null;
  }

  Future<void> _go() async {
    if (_submitting) return;
    final v = _id.text.trim();
    final err = _validate(v);
    if (err != null) {
      setState(() => _err = err);
      return;
    }

    setState(() {
      _err = null;
      _submitting = true;
    });

    // feedback เล็กน้อย
    await Future.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;

    setState(() => _submitting = false);

    // ไปหน้า Detail
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CableDetailScreen(cableId: v)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;
    final onSurface = theme.colorScheme.onSurface;

    return Scaffold(
      appBar: AppBar(title: const Text('จัดการสาย/วัดระยะ (GPS)')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Card(
              elevation: 3,
              color: surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: onSurface.withOpacity(.06)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.cable, color: theme.colorScheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          'ระบุ Cable ID',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    /// ใช้ ValueListenableBuilder เพื่ออัปเดต suffixIcon อัตโนมัติ
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _id,
                      builder: (context, value, _) {
                        return TextField(
                          controller: _id,
                          autofocus: (widget.initialCableId == null),
                          decoration: InputDecoration(
                            hintText: 'เช่น 0001, A-12, JOB_007',
                            labelText: 'Cable ID',
                            prefixIcon: const Icon(Icons.tag),
                            suffixIcon:
                                (value.text.isNotEmpty)
                                    ? IconButton(
                                      onPressed: () {
                                        _id.clear();
                                        setState(() => _err = null);
                                      },
                                      icon: const Icon(Icons.clear, size: 18),
                                      tooltip: 'ล้างค่า',
                                    )
                                    : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            errorText: _err,
                            filled: true,
                          ),
                          textInputAction: TextInputAction.done,
                          onChanged: (_) {
                            if (_err != null) setState(() => _err = null);
                          },
                          onSubmitted: (_) => _go(),
                        );
                      },
                    ),

                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _submitting ? null : _go,
                      icon:
                          _submitting
                              ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                              : const Icon(Icons.chevron_right_rounded),
                      label: Text(_submitting ? 'กำลังไป…' : 'ต่อไป'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),

                    const SizedBox(height: 6),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child:
                          (_err == null)
                              ? const SizedBox.shrink()
                              : Padding(
                                key: ValueKey(_err),
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  _err!,
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ),
                    ),

                    if (widget.initialCableId != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'เติมจากการสแกน: ${widget.initialCableId}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(.7),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
