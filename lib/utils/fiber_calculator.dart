// lib/utils/fiber_calculator.dart
import '../data/fiber_colors.dart';
import '../models/fiber_color_result.dart';

class FiberCalculator {
  static const int coresPerTube = 12;

  /// คำนวณรหัสสีของใยแก้วนำแสงจากลำดับ Core
  ///
  /// [coreSequenceNumber] คือลำดับของ Core ที่ต้องการ (เริ่มต้นจาก 1)
  /// คืนค่าเป็น [FiberColorResult] ที่ประกอบด้วยชื่อสี Tube, ชื่อสี Core,
  /// ลำดับ Tube และลำดับ Core ภายใน Tube
  static FiberColorResult calculateFiberColor(int coreSequenceNumber) {
    if (coreSequenceNumber <= 0) {
      throw ArgumentError('ลำดับ Core ต้องมากกว่า 0');
    }

    // ปรับ coreSequenceNumber ให้เป็น base-0 index สำหรับการคำนวณ (0, 1, ..., 11, 12, ...)
    // เช่น core 1 จะเป็น index 0, core 12 จะเป็น index 11
    int adjustedCoreIndex = coreSequenceNumber - 1;

    // คำนวณลำดับ Tube (base-0 index)
    // ใช้วิธีหารเอาเศษ (~) เพื่อหาจำนวน Tube ที่เต็มไปแล้ว
    int tubeIndex = adjustedCoreIndex ~/ coresPerTube;

    // คำนวณลำดับ Core ภายใน Tube (base-0 index)
    // ใช้ modulo (%) เพื่อหาตำแหน่งของ Core ใน Tube ปัจจุบัน
    int coreIndexInTube = adjustedCoreIndex % coresPerTube;

    // ดึงชื่อสีจาก List FiberColors.names
    // ใช้ tubeIndex % FiberColors.names.length เพื่อให้สี Tube วนซ้ำเมื่อมี Tube มากกว่า 12
    String tubeColorName = FiberColors.getName(tubeIndex);
    String coreColorName = FiberColors.getName(coreIndexInTube);

    // คืนค่าผลลัพธ์ในรูปแบบ FiberColorResult
    return FiberColorResult(
      tubeColorName: tubeColorName,
      coreColorName: coreColorName,
      tubeNumber: tubeIndex + 1, // แปลงกลับเป็น base-1 index สำหรับการแสดงผล
      coreNumberInTube:
          coreIndexInTube + 1, // แปลงกลับเป็น base-1 index สำหรับการแสดงผล
    );
  }
}
