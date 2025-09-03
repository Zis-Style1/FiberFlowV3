// lib/models/fiber_color_result.dart
class FiberColorResult {
  final String tubeColorName;
  final String coreColorName;
  final int tubeNumber; // ลำดับของ Tube (เริ่มต้นที่ 1)
  final int coreNumberInTube; // ลำดับของ Core ใน Tube นั้นๆ (เริ่มต้นที่ 1)

  FiberColorResult({
    required this.tubeColorName,
    required this.coreColorName,
    required this.tubeNumber,
    required this.coreNumberInTube,
  });
}
