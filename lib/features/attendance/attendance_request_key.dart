// Request key yang unik pada satu perintah mutasi; tanpa paket baru.
import 'dart:math';

String newAttendanceRequestKey() {
  final rng = Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // UUID versi 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final raw = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${raw.substring(0, 8)}-${raw.substring(8, 12)}-'
      '${raw.substring(12, 16)}-${raw.substring(16, 20)}-${raw.substring(20)}';
}
