import 'package:flutter_test/flutter_test.dart';
import 'package:campus_app/features/chatbot/campus_chat_answers.dart';
import 'package:campus_app/features/chatbot/campus_chat_repository.dart';

void main() {
  test('R04: intent riwayat/detail presensi tidak menjadi jadwal', () {
    expect(
      CampusAnswers.query('riwayat presensi saya')?.topic,
      CampusTopic.attendance,
    );
    expect(
      CampusAnswers.query('detail presensi pertemuan 2 CSF101')?.topic,
      CampusTopic.attendance,
    );
    expect(
      CampusAnswers.query('jadwal realisasi pertemuan')?.topic,
      CampusTopic.schedule,
    );
  });
}
