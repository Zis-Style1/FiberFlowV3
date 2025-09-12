// lib/screens/route_measure_screen.dart
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/location_service.dart';
import '../repositories/fiber_repository.dart';

class RouteMeasureScreen extends StatefulWidget {
  final String cableId;
  const RouteMeasureScreen({super.key, required this.cableId});

  @override
  State<RouteMeasureScreen> createState() => _RouteMeasureScreenState();
}

class _RouteMeasureScreenState extends State<RouteMeasureScreen> {
  final _loc = LocationService();
  final _repo = FiberRepository();

  Position? _start;
  Position? _end;
  bool _busy = false;
  String? _info;

  Future<void> _pickStart() async {
    setState(() {
      _busy = true;
      _info = null;
    });
    final p = await _loc.getCurrentPosition();
    setState(() {
      _start = p;
      _busy = false;
      _info = p == null ? 'ตั้งจุดเริ่มไม่สำเร็จ' : 'ตั้งจุดเริ่มเรียบร้อย';
    });
  }

  Future<void> _pickEndAndSave() async {
    if (_start == null) {
      setState(() => _info = 'กรุณาตั้งจุดเริ่ม (A) ก่อน');
      return;
    }
    setState(() {
      _busy = true;
      _info = null;
    });

    final p = await _loc.getCurrentPosition();
    if (p == null) {
      setState(() {
        _busy = false;
        _info = 'ตั้งจุดสิ้นสุดไม่สำเร็จ';
      });
      return;
    }
    _end = p;

    final d = Geolocator.distanceBetween(
      _start!.latitude,
      _start!.longitude,
      _end!.latitude,
      _end!.longitude,
    );

    final ref = await _repo.upsertFiber(cableId: widget.cableId);
    await _repo.saveRoute(
      docId: ref.id,
      latA: _start!.latitude,
      lngA: _start!.longitude,
      latB: _end!.latitude,
      lngB: _end!.longitude,
      distance: d,
    );

    setState(() {
      _busy = false;
      _info = 'บันทึกสำเร็จ: ${d.toStringAsFixed(2)} m';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'สาย: ${widget.cableId}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),

          Card(
            child: ListTile(
              leading: const Icon(Icons.play_arrow_rounded),
              title: const Text('จุดเริ่ม (A)'),
              subtitle: Text(
                _start == null
                    ? 'ยังไม่ได้ตั้ง'
                    : '(${_start!.latitude.toStringAsFixed(6)}, ${_start!.longitude.toStringAsFixed(6)})',
              ),
              trailing: FilledButton(
                onPressed: _busy ? null : _pickStart,
                child: const Text('ตั้ง A'),
              ),
            ),
          ),
          const SizedBox(height: 8),

          Card(
            child: ListTile(
              leading: const Icon(Icons.flag_rounded),
              title: const Text('จุดสิ้นสุด (B)'),
              subtitle: Text(
                _end == null
                    ? 'ยังไม่ได้ตั้ง'
                    : '(${_end!.latitude.toStringAsFixed(6)}, ${_end!.longitude.toStringAsFixed(6)})',
              ),
              trailing: FilledButton(
                onPressed: _busy ? null : _pickEndAndSave,
                child: const Text('ตั้ง B & บันทึก'),
              ),
            ),
          ),

          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(),
            ),
          if (_info != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_info!, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}
