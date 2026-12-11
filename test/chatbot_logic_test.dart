// Uji aturan draf, keterbatasan data, dan proses AI tanpa ketergantungan server nyata.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:campus_app/data/lecturer_repository.dart';
import 'package:campus_app/data/student_profile.dart';
import 'package:campus_app/features/chatbot/chat_models.dart';
import 'package:campus_app/features/chatbot/chat_controller.dart';
import 'package:campus_app/features/chatbot/chat_protocol.dart';
import 'package:campus_app/features/chatbot/ollama_service.dart';
import 'package:campus_app/features/chatbot/siakad_context.dart';

void main() {
  test('Surat wajib bukti, tanggal valid, dan urutan tanggal', () {
    final draft = StudentDraft(DraftKind.letter);
    expect(draft.validate(), isNotNull);
    draft.fields.addAll({
      'Nama': 'Mahasiswa uji',
      'NIM': 'uji',
      'Penerima': 'Petugas',
      'Tanggal mulai': '2026-10-16',
      'Tanggal akhir': '2026-10-17',
      'Alasan': 'Keperluan keluarga',
    });
    expect(draft.validate(), contains('bukti'));
    expect(draft.compose, throwsStateError);
    draft.attachments.add(
      DraftAttachment('bukti.pdf', Uint8List.fromList(utf8.encode('%PDF-1.7'))),
    );
    expect(draft.validate(), isNull);
    expect(draft.compose(), contains('BELUM DIKIRIM'));
    expect(draft.compose(), contains('Keperluan keluarga'));
    draft.fields['Tanggal akhir'] = '2026-10-15';
    expect(draft.validate(), contains('mendahului'));
    draft.fields['Tanggal akhir'] = '2026-02-31';
    expect(draft.validate(), contains('valid'));
  });

  test('Lampiran menolak kosong, terlalu besar, dan ekstensi palsu', () {
    expect(DraftAttachment.validate('bukti.pdf', Uint8List(0)), isNotNull);
    expect(
      DraftAttachment.validate('bukti.pdf', Uint8List(5 * 1024 * 1024 + 1)),
      isNotNull,
    );
    expect(
      DraftAttachment.validate('bukti.pdf', Uint8List.fromList([1, 2, 3])),
      isNotNull,
    );
    expect(
      DraftAttachment.validate(
        'bukti.exe',
        Uint8List.fromList(utf8.encode('%PDF-1.7')),
      ),
      isNotNull,
    );
    expect(
      DraftAttachment.validate(
        'bukti.pdf',
        Uint8List.fromList(utf8.encode('%PDF-1.7')),
      ),
      isNull,
    );
  });

  test(
    'Data pribadi tidak diteruskan ke model dan input kosong diabaikan',
    () async {
      final fake = _FakeChat();
      final chat = ChatController(service: fake);
      await chat.enableAi();
      await chat.send('   ');
      expect(chat.messages.length, 1);
      await chat.send('Berapa IPK saya?');
      expect(fake.calls, 0);
      expect(chat.messages.last.text, contains('belum terhubung'));
      expect(chat.messages.last.isAi, isFalse);
      chat.dispose();
    },
  );

  test('Klik ganda, retry, pembatalan, dan balasan setelah logout', () async {
    final fake = _FakeChat();
    final chat = ChatController(service: fake);
    await chat.enableAi();
    final first = chat.send('Bagaimana alur KRS di SIAKAD?');
    await chat.send('Bagaimana alur KRS di SIAKAD?');
    expect(fake.calls, 1);
    fake.pending.completeError(const ChatServiceException('Tidak tersambung'));
    await first;
    expect(chat.canRetry, isTrue);
    final retry = chat.retry();
    expect(chat.messages.where((m) => m.isUser).length, 1);
    fake.pending.complete('Alur KRS dilakukan pada menu KRS SIAKAD.');
    await retry;
    expect(chat.messages.last.isAi, isTrue);
    final canceled = chat.send('Jelaskan lebih lanjut');
    chat.useGuided();
    fake.pending.complete('Balasan terlambat');
    await canceled;
    expect(chat.messages.any((m) => m.text == 'Balasan terlambat'), isFalse);
    await chat.enableAi();
    final afterLogout = chat.send('Bagaimana alur bimbingan TA di SIAKAD?');
    chat.dispose();
    fake.pending.complete('Tidak boleh tampil');
    await afterLogout;
    expect(chat.messages, isEmpty);
  });

  test('Ollama mati tetap menyediakan bantuan terpandu', () async {
    final service = OllamaService(
      clientFactory: () =>
          MockClient((_) async => throw http.ClientException('offline')),
    );
    final chat = ChatController(service: service);
    await chat.enableAi();
    expect(chat.mode, ChatMode.guided);
    expect(chat.error, contains('belum terhubung'));
    await chat.send('Buat surat izin');
    expect(chat.messages.last.text, contains('simulasi lokal'));
    expect(chat.messages.last.actions, contains(HelpTopic.letter));
    chat.dispose();
  });

  test(
    'HTTP memeriksa model, system prompt, stream, dan jawaban UTF-8',
    () async {
      final service = OllamaService(
        clientFactory: () => MockClient((request) async {
          expect(request.url.host, '127.0.0.1');
          expect(request.url.port, 11435);
          if (request.method == 'GET') {
            return http.Response('{"models":[{"name":"qwen2.5:1.5b"}]}', 200);
          }
          final body = jsonDecode(request.body) as Map;
          expect(body['stream'], isFalse);
          expect(body['messages'][0]['role'], 'system');
          expect(body['messages'][0]['content'], contains('BELUM terhubung'));
          expect(body['messages'][1]['content'], 'Halo');
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'done': true,
                'done_reason': 'stop',
                'message': {
                  'content': jsonEncode({
                    'category': 'study',
                    'status': 'general',
                    'answer': 'Halo, mari belajar!',
                    'missing_information': [],
                    'references': [],
                    'action': 'none',
                  }),
                },
              }),
            ),
            200,
          );
        }),
      );
      await service.check();
      expect(
        await service.reply([const ChatMessage('Halo', isUser: true)]),
        'Halo, mari belajar!',
      );
    },
  );

  test(
    'Model hilang dan respons rusak menghasilkan pesan yang jelas',
    () async {
      final service = OllamaService(
        clientFactory: () => MockClient(
          (request) async => http.Response(
            request.method == 'GET' ? '{"models":[]}' : '{}',
            200,
          ),
        ),
      );
      await expectLater(service.check(), throwsA(isA<ChatServiceException>()));
      await expectLater(
        service.reply([const ChatMessage('Halo', isUser: true)]),
        throwsA(isA<ChatServiceException>()),
      );
    },
  );
  test('Pertanyaan di luar SIAKAD ditolak tanpa memanggil AI dan konteks SIAKAD diteruskan', () async {
    final fake = _FakeChat();
    final chat = ChatController(service: fake);
    chat.siakadContextProvider = () => 'Konteks SIAKAD uji';
    await chat.enableAi();

    await chat.send('Resep nasi goreng paling enak');
    expect(fake.calls, 0);
    expect(chat.messages.last.label, 'Di luar lingkup SIAKAD');
    expect(
      chat.messages.last.text,
      contains('khusus membantu informasi di dalam SIAKAD'),
    );

    // False positive trap: mengandung kata "jadwal" & "nilai" tapi topik eksternal.
    await chat.send('Jadwal pertandingan bola malam ini jam berapa?');
    expect(fake.calls, 0);
    expect(chat.messages.last.label, 'Di luar lingkup SIAKAD');

    await chat.send('Berapa nilai tukar rupiah ke dolar hari ini?');
    expect(fake.calls, 0);
    expect(chat.messages.last.label, 'Di luar lingkup SIAKAD');

    final future = chat.send('Bagaimana alur KRS di SIAKAD?');
    expect(fake.calls, 1);
    expect(fake.lastContext, 'Konteks SIAKAD uji');
    fake.pending.complete('Gunakan menu KRS di SIAKAD.');
    await future;
    expect(chat.messages.last.isAi, isTrue);

    final mkFuture = chat.send(
      'Apa saja mata kuliah yang saya ampu di SIAKAD semester ini?',
    );
    expect(fake.calls, 2);
    fake.pending.complete('Anda mengampu IF2104 dan IF3201.');
    await mkFuture;
    expect(chat.messages.last.text, contains('IF2104'));
    chat.dispose();
  });

  test('Mode terpandu dosen menjawab spesifik dari SiakadKnowledge & quickPrompts sesuai peran', () async {
    const repo = DemoLecturerRepository();
    final dos1Data = await repo.load('DOS001', now: DateTime(2026, 10, 12, 9));
    final dos2Data = await repo.load('DOS002', now: DateTime(2026, 10, 12, 9));

    final k1 = SiakadContextBuilder.fromLecturer(
      user: const StudentProfile(
        nim: 'DOS001',
        role: UserRole.lecturer,
        lecturerType: LecturerType.academic,
      ),
      data: dos1Data,
    );
    final k2 = SiakadContextBuilder.fromLecturer(
      user: const StudentProfile(
        nim: 'DOS002',
        role: UserRole.lecturer,
        lecturerType: LecturerType.academicAndThesis,
      ),
      data: dos2Data,
    );

    expect(k1.quickPrompts.any((p) => p.$1.contains('TA')), isFalse);
    expect(k2.quickPrompts.any((p) => p.$1.contains('TA')), isTrue);

    final chat = ChatController(service: _FakeChat());
    chat.knowledgeProvider = () => k2;

    await chat.send('Siapa saja mahasiswa PA yang menunggu ACC KRS?');
    expect(chat.messages.last.text, contains('Salsabila Hamka'));
    expect(chat.messages.last.label, 'Info SIAKAD · data akun aktif');

    await chat.send('Siapa mahasiswa bimbingan TA yang siap sidang?');
    expect(chat.messages.last.text, contains('Nadia Safitri'));

    // ChatProtocol.parse memperbolehkan rujukan data akademik saat konteks SIAKAD tersedia.
    final validJson = jsonEncode({
      'category': 'study',
      'status': 'general',
      'answer': 'Berdasarkan data akademik Anda, Fajar Ramadhan siap sidang.',
      'missing_information': <String>[],
      'references': <String>[],
      'action': 'none',
    });
    expect(
      ChatProtocol.parse(validJson, ChatTask.study, hasSiakadContext: true),
      contains('Fajar Ramadhan'),
    );
    expect(
      () => ChatProtocol.parse(
        validJson,
        ChatTask.study,
        hasSiakadContext: false,
      ),
      throwsFormatException,
    );

    chat.dispose();
  });

  test('Chatbot penuh untuk Dosen Akademik (DOS001) dan Dosen Pembimbing TA (DOS002)', () async {
    const repo = DemoLecturerRepository();
    final refNow = DateTime(2026, 10, 12, 9);
    final dos1Data = await repo.load('DOS001', now: refNow);
    final dos2Data = await repo.load('DOS002', now: refNow);

    final k1 = SiakadContextBuilder.fromLecturer(
      user: const StudentProfile(
        nim: 'DOS001',
        role: UserRole.lecturer,
        lecturerType: LecturerType.academic,
      ),
      data: dos1Data,
      now: refNow,
    );
    final k2 = SiakadContextBuilder.fromLecturer(
      user: const StudentProfile(
        nim: 'DOS002',
        role: UserRole.lecturer,
        lecturerType: LecturerType.academicAndThesis,
      ),
      data: dos2Data,
      now: refNow,
    );

    // Bantuan cepat (sidebar/drawer) sesuai peran
    expect(k1.helpItems.any((h) => h.label.contains('Beban Mengajar')), isTrue);
    expect(k1.helpItems.any((h) => h.label.contains('Bimbingan TA')), isFalse);
    expect(k2.helpItems.any((h) => h.label.contains('Bimbingan TA')), isTrue);
    expect(k2.helpItems.any((h) => h.label.contains('Rubrik TA')), isTrue);

    // Pengujian lengkap Dosen Akademik (DOS001)
    final chat1 = ChatController(service: _FakeChat());
    chat1.knowledgeProvider = () => k1;
    await chat1.loadHistory();
    expect(chat1.messages.first.text, contains('Dr. Budi Santoso'));

    await chat1.send('Bagaimana ringkasan profil dan beban mengajar saya?');
    expect(chat1.messages.last.text, contains('0315018501'));
    expect(chat1.messages.last.text, contains('11 SKS'));

    await chat1.send('Apa jadwal mengajar saya hari ini?');
    expect(chat1.messages.last.text, contains('IF2104'));
    expect(chat1.messages.last.text, isNot(contains('IF1102')));

    await chat1.send('Apa jadwal mengajar saya besok?');
    expect(chat1.messages.last.text, contains('IF1102'));
    expect(chat1.messages.last.text, isNot(contains('IF2104')));

    await chat1.send('Info mata kuliah IF2104');
    expect(chat1.messages.last.text, contains('Struktur Data'));

    await chat1.send('Siapa mahasiswa PA yang perlu revisi?');
    expect(chat1.messages.last.text, contains('Bagas Prakoso'));

    await chat1.send('Siapa mahasiswa PA yang KRS-nya sudah disetujui?');
    expect(chat1.messages.last.text, contains('Reifan Ardissa'));

    await chat1.send('Bagas Prakoso');
    expect(chat1.messages.last.text, contains('20240801014'));

    await chat1.send('Bagaimana status kotak masuk hasil izin saya?');
    expect(chat1.messages.last.text, contains('Hasil Izin'));

    await chat1.send('Siapa mahasiswa bimbingan TA saya?');
    expect(chat1.messages.last.text, contains('tanpa tugas Pembimbing TA'));

    await chat1.send('Siapa saja mahasiswa akhir semester 9 bimbingan PA saya?');
    expect(chat1.messages.last.text, contains('Raka Pratama Wijaya'));
    expect(chat1.messages.last.text, contains('Anisa Nur Fadilah'));
    expect(chat1.messages.last.text, contains('Jaringan & Keamanan Siber'));

    await chat1.send('Siapa mahasiswa PA yang IPS-nya turun dan apa alasannya?');
    expect(chat1.messages.last.text, contains('Raka Pratama Wijaya'));
    expect(chat1.messages.last.text, contains('2.48'));
    expect(chat1.messages.last.text, contains('NOC shift malam'));

    await chat1.send('Bagaimana clustering peminatan dan mata kuliah mahasiswa PA saya?');
    expect(chat1.messages.last.text, contains('Jaringan & Keamanan Siber'));
    expect(chat1.messages.last.text, contains('IF4402'));

    await chat1.send('Raka Pratama Wijaya');
    expect(chat1.messages.last.text, contains('Keamanan Jaringan Lanjut'));
    expect(chat1.messages.last.text, contains('Alasan IPS Turun'));
    chat1.dispose();

    // Pengujian lengkap Dosen Akademik + Pembimbing TA (DOS002 · selaras cipeng_work)
    final chat2 = ChatController(service: _FakeChat());
    chat2.knowledgeProvider = () => k2;
    await chat2.loadHistory();
    expect(chat2.messages.first.text, contains('Prof. Dr. Sri Wahyuni'));

    await chat2.send('Siapa mahasiswa TA yang menunggu review atau ACC tahap?');
    expect(chat2.messages.last.text, contains('ACC Pendaftaran Sidang'));
    expect(chat2.messages.last.text, contains('Revisi Bab 4 Diajukan'));

    await chat2.send('Siapa mahasiswa bimbingan TA sebagai pembimbing 2?');
    expect(chat2.messages.last.text, contains('Taufiqurrahman'));
    expect(chat2.messages.last.text, isNot(contains('Nadia Safitri')));

    await chat2.send('Siapa mahasiswa TA di tahap penelitian?');
    expect(chat2.messages.last.text, contains('Rian Hidayat'));

    await chat2.send('Nadia Safitri');
    expect(chat2.messages.last.text, contains('IndoBERT'));
    expect(chat2.messages.last.text, contains('Sidang Skripsi'));

    await chat2.send('Jadwal seminar proposal saya kapan?');
    expect(chat2.messages.last.text, contains('Rian Hidayat'));
    expect(chat2.messages.last.text, isNot(contains('Dimas Wahyu Pratama')));

    await chat2.send('Bagaimana rubrik penilaian seminar proposal dan sidang?');
    expect(chat2.messages.last.text, contains('Metodologi & implementasi (35%)'));

    // Guard ketat khusus peran Dosen PA: tolak topik luar kampus & di luar peran Dosen PA.
    await chat2.send('Resep rendang daging sapi');
    expect(chat2.messages.last.label, 'Di luar lingkup SIAKAD');
    expect(chat2.messages.last.text, contains('peran Dosen PA'));
    expect(chat2.messages.last.choices, isNotEmpty);

    await chat2.send('Bagaimana cara bayar tagihan UKT?');
    expect(chat2.messages.last.label, 'Di luar lingkup SIAKAD');
    expect(chat2.messages.last.text, contains('peran Dosen PA'));

    // Prompt AI lokal menyertakan direktif khusus peran Dosen PA.
    final paContext = k2.contextForQuery('Siapa mahasiswa semester 9 yang IPS turun?');
    final sysPrompt = ChatProtocol.instructions(
      ChatTask.study,
      topicText: 'semester 9 ips turun',
      siakadContext: paContext,
    );
    expect(sysPrompt, contains('ATURAN KHUSUS PERAN DOSEN PA'));
    // Mode AI Lokal aktif tetap menjawab data faktual secara instan & 100% akurat
    // tanpa risiko halusinasi model kecil (misal tidak tertukar nama & judul TA).
    final hybridFake = _FakeChat();
    final hybridChat = ChatController(service: hybridFake);
    hybridChat.knowledgeProvider = () => k2;
    await hybridChat.enableAi();
    expect(hybridChat.mode, ChatMode.localAi);
    await hybridChat.send('Siapa mahasiswa bimbingan TA yang siap sidang?');
    expect(hybridFake.calls, 0);
    expect(hybridChat.messages.last.text, contains('Nadia Safitri'));
    expect(hybridChat.messages.last.text, contains('IndoBERT'));
    expect(hybridChat.messages.last.text, isNot(contains('YOLOv8')));

    // Uji kecerdasan analitik baru (Prioritas Eksekutif, Statistik IPK, Lulusan, Kelebihan SKS, Before-After TA)
    await hybridChat.send('Apa ringkasan prioritas eksekutif dan tindak lanjut hari ini?');
    expect(hybridChat.messages.last.text, contains('Rendy Pratama Putra'));
    expect(hybridChat.messages.last.text, contains('Amanda Putri Lestari'));
    expect(hybridChat.messages.last.text, contains('Nadia Safitri'));

    await hybridChat.send('Bagaimana analisis statistik IPK tertinggi, terendah, dan distribusi peminatan PA?');
    expect(hybridChat.messages.last.text, contains('Rata-rata IPK'));
    expect(hybridChat.messages.last.text, contains('Salsabila Hamka'));
    expect(hybridChat.messages.last.text, contains('Rendy Pratama Putra'));

    await hybridChat.send('Siapa saja mahasiswa bimbingan PA yang sudah lulus atau yudisium?');
    expect(hybridChat.messages.last.text, contains('Bagus Ramadhan'));
    expect(hybridChat.messages.last.text, contains('144/144'));

    await hybridChat.send('Siapa mahasiswa PA yang kelebihan SKS?');
    expect(hybridChat.messages.last.text, contains('Amanda Putri Lestari'));
    expect(hybridChat.messages.last.text, contains('22/20 SKS'));

    await hybridChat.send('Bagaimana status komparasi Before-After revisi skripsi mahasiswa bimbingan saya?');
    expect(hybridChat.messages.last.text, contains('Dimas Wahyu Pratama'));
    expect(hybridChat.messages.last.text, contains('Farhan Maulana'));
    expect(hybridChat.messages.last.text, contains('ROUGE'));
    hybridChat.dispose();

    chat2.dispose();
  });
}

// Model tiruan memberi kendali kapan jawaban selesai agar balapan async bisa diuji.
class _FakeChat implements ChatService {
  int calls = 0;
  String? lastContext;
  Completer<String> pending = Completer<String>();
  @override
  Future<void> check() async {}
  @override
  Future<String> reply(List<ChatMessage> history, {String? siakadContext}) {
    calls++;
    lastContext = siakadContext;
    pending = Completer<String>();
    return pending.future;
  }

  @override
  void cancel() {}
}
