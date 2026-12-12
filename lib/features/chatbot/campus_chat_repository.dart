// Read-only chatbot adapter. Never call m2_snapshot: it reconciles academic state.
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/account_operation.dart';
import '../../data/profile_repository.dart';
import '../../data/student_profile.dart';
import '../academic/academic_repository.dart' show Json, rows;

enum CampusTopic {
  profile,
  krs,
  khs,
  schedule,
  attendance,
  payments,
  curriculum,
  equivalence,
  registration,
  permission,
  procedure,
}

class CampusQuery {
  const CampusQuery(this.topic, this.text, {this.semester, this.year});
  final CampusTopic topic;
  final String text;
  final int? semester, year;
}

class CampusData {
  const CampusData(this.profile, this.now, this.data);
  final StudentProfile profile;
  final DateTime now;
  final Json data;
}

abstract class CampusChatRepository {
  String? get userId;
  Future<CampusData> load(CampusQuery query);
}

class SupabaseCampusChatRepository implements CampusChatRepository {
  SupabaseCampusChatRepository(this.client);
  final SupabaseClient client;
  @override
  String? get userId => client.auth.currentUser?.id;

  @override
  Future<CampusData> load(CampusQuery query) async {
    final operation = AccountOperation(client, null);
    final owner = operation.userId!;
    Future<List<Json>> read(
      String table, {
      Json filters = const {},
      String? inColumn,
      List<String>? ids,
    }) async {
      operation.check();
      if (inColumn != null && (ids == null || ids.isEmpty)) return [];
      var request = client.from(table).select();
      for (final filter in filters.entries) {
        request = request.eq(filter.key, filter.value);
      }
      if (inColumn != null) request = request.inFilter(inColumn, ids!);
      final result = rows(
        await request.limit(1001).timeout(const Duration(seconds: 25)),
      );
      operation.check();
      if (result.length >= 1000) {
        throw const ProfileException(
          'Data mencapai batas baca. Periksa daftar lengkap melalui halaman fitur.',
        );
      }
      return result;
    }

    Future<dynamic> rpc(String name, [Json? params]) async {
      operation.check();
      final result = await client
          .rpc(name, params: params)
          .timeout(const Duration(seconds: 25));
      operation.check();
      return result;
    }

    final profileRows = await read('profiles', filters: {'id': owner});
    if (profileRows.length != 1) {
      throw const ProfileException('Profil atau sesi tidak tersedia.');
    }
    final p = profileRows.single;
    final StudentProfile profile;
    if (p['role'] == 'student') {
      final students = await read('students', filters: {'user_id': owner});
      if (students.length != 1) {
        throw const ProfileException('Data mahasiswa tidak tersedia.');
      }
      profile = StudentProfile.fromRows(p, students.single);
    } else {
      profile = StudentProfile.fromStaffRows(
        p,
        Map<String, dynamic>.from(await rpc('m2_staff_identity') as Map),
      );
    }
    final session = await rpc('profile_session_status');
    if (session is! Map) {
      throw const ProfileException('Sesi berakhir. Masuk ulang.');
    }
    final now = DateTime.parse(session['server_now'] as String).toUtc();
    final data = <String, dynamic>{};
    // F-05: the active M2 academic profile and permission PA must be read from
    // authoritative registration/assignment data, not inferred from NIM or
    // silently substituted for the older `students` profile fields.
    // This RPC is read-only, session-bound and returns only the current user.
    if (query.topic == CampusTopic.profile &&
        profile.role == UserRole.student) {
      final context = await rpc('m2_chat_profile_context');
      if (context != null) {
        if (context is! Map) {
          throw const ProfileException('Konteks akademik tidak valid.');
        }
        final academic = Map<String, dynamic>.from(context);
        if (academic['period_id'] is! String) {
          throw const ProfileException('Periode akademik tidak valid.');
        }
        data['academic_profile'] = academic;
      }
    }
    if (query.topic == CampusTopic.permission) {
      // Stable, assignment-scoped inbox. Does not mark notices read or decide requests.
      final inbox = Map<String, dynamic>.from(
        await rpc('m2_permission_inbox') as Map,
      );
      data['permissions'] = rows(inbox['requests']);
    }
    final student = profile.role == UserRole.student;
    // CP7: sumber presensi semata-mata RPC baca untuk akun yang sedang masuk.
    // Tidak membaca roster orang lain dan tidak menyimpan hasil snapshot global.
    if (query.topic == CampusTopic.attendance && student) {
      final registrationRows = await read(
        'm2_registrations',
        filters: {'user_id': owner},
      );
      // Pilih semester eksplisit dulu, tahun akademik kemudian periode aktif.
      final candidates = registrationRows
          .where(
            (r) =>
                (query.semester == null || r['semester'] == query.semester) &&
                (query.year == null ||
                    r['period_id'].toString().startsWith('${query.year}-')),
          )
          .toList();
      final periods = await read('m2_periods');
      final byId = {for (final p in periods) p['id']: p};
      candidates.sort((a, b) {
        bool current(Json r) {
          final period = byId[r['period_id']];
          if (period == null) return false;
          final starts = DateTime.tryParse(period['starts_at'].toString());
          final ends = DateTime.tryParse(period['ends_at'].toString());
          return starts != null &&
              ends != null &&
              !now.isBefore(starts) &&
              now.isBefore(ends);
        }

        final active = (current(b) ? 1 : 0).compareTo(current(a) ? 1 : 0);
        if (active != 0) return active;
        return b['period_id'].toString().compareTo(a['period_id'].toString());
      });
      if (candidates.isNotEmpty) {
        final period = candidates.first['period_id'].toString();
        String? offering;
        final course = RegExp(r'\b[A-Za-z]{2,4}\d{3}\b')
            .firstMatch(query.text)
            ?.group(0)
            ?.toUpperCase();
        if (course != null) {
          final items = await read(
            'm2_krs_items',
            filters: {'user_id': owner, 'period_id': period},
          );
          final offerings = await read(
            'm2_offerings',
            inColumn: 'id',
            ids: items.map((x) => x['offering_id'].toString()).toList(),
          );
          final matches = offerings
              .where((o) => o['course_code'] == course)
              .toList();
          if (matches.length == 1) offering = matches.single['id'].toString();
          if (matches.length > 1) data['attendance_ambiguous_course'] = course;
          if (matches.isEmpty) data['attendance_unknown_course'] = course;
        }
        if (data['attendance_ambiguous_course'] == null &&
            data['attendance_unknown_course'] == null) {
          final summary = await rpc('d26_m1_attendance_read', {
            'p_mode': 'own_summary',
            'p_period': period,
            'p_filters': {'offering_id': ?offering},
            'p_limit': 50,
          });
          data['attendance'] = summary;
          data['attendance_period'] = period;
          data['attendance_course'] = course;
          final intentHistory = RegExp(
            r'\b(riwayat|histori|history|catatan|detail|rincian)\b',
          ).hasMatch(query.text);
          final intentDetail = RegExp(r'\b(detail|rincian|catatan pertemuan)\b')
              .hasMatch(query.text);
          if (intentHistory) {
            // Own scope enforced on every RPC; no arbitrary student UUID.
            final history = <Json>[];
            Json? cursor;
            // Hard bound to prevent accidentally materializing all semesters.
            for (var page = 0; page < 10; page++) {
              final raw = await rpc('d26_m1_attendance_read', {
                'p_mode': 'own_history',
                'p_period': period,
                'p_filters': {'offering_id': ?offering},
                'p_limit': 50,
                'p_cursor': cursor,
              });
              if (raw is! Map || raw['data'] is! List) {
                throw const ProfileException('Riwayat presensi tidak valid.');
              }
              history.addAll(rows(raw['data']));
              final next = raw['next_cursor'];
              if (next is! Map) {
                cursor = null;
                break;
              }
              cursor = Map<String, dynamic>.from(next);
            }
            data['attendance_history'] = history;
            data['attendance_history_truncated'] = cursor != null;
            if (intentDetail) {
              // Detail wajib menunjuk satu pertemuan yang ditemukan dalam
              // riwayat akun sendiri. Jangan mengambil UUID langsung dari chat.
              final meeting = int.tryParse(
                RegExp(r'\bpertemuan\s*(?:ke\s*)?(\d+)\b')
                        .firstMatch(query.text)
                        ?.group(1) ??
                    '',
              );
              if (meeting == null) {
                data['attendance_detail_needs_meeting'] = true;
              } else {
                final matches = history
                    .where(
                      (item) =>
                          int.tryParse(item['meeting'].toString()) == meeting,
                    )
                    .toList();
                if (matches.length == 1) {
                  final raw = await rpc('d26_m1_attendance_read', {
                    'p_mode': 'own_detail',
                    'p_period': period,
                    'p_filters': {
                      'session_id': matches.single['session_id'],
                      'offering_id': ?offering,
                    },
                    'p_limit': 50,
                  });
                  if (raw is! Map || raw['data'] is! List) {
                    throw const ProfileException(
                      'Detail presensi tidak valid.',
                    );
                  }
                  data['attendance_detail'] = rows(raw['data']);
                } else if (matches.length > 1) {
                  data['attendance_detail_ambiguous'] = true;
                } else {
                  data['attendance_detail_not_found'] = true;
                }
              }
            }
          }
        }
      } else {
        data['attendance_period_missing'] = true;
      }
    }
    if (student &&
        ![
          CampusTopic.profile,
          CampusTopic.khs,
          CampusTopic.attendance,
          CampusTopic.permission,
          CampusTopic.procedure,
        ].contains(query.topic)) {
      final registrations = await read(
        'm2_registrations',
        filters: {'user_id': owner},
      );
      final periods = await read('m2_periods');
      final byId = {for (final p in periods) p['id']: p};
      int rank(Json r) {
        final p = byId[r['period_id']];
        if (p == null) return 4;
        if (!now.isBefore(DateTime.parse(p['starts_at'])) &&
            now.isBefore(DateTime.parse(p['ends_at']))) {
          return 0;
        }
        if (!now.isBefore(DateTime.parse(p['registration_opens'])) &&
            now.isBefore(DateTime.parse(p['starts_at']))) {
          return 1;
        }
        return now.isBefore(DateTime.parse(p['starts_at'])) ? 2 : 3;
      }

      final candidates =
          registrations
              .where(
                (r) =>
                    byId.containsKey(r['period_id']) &&
                    (query.topic == CampusTopic.curriculum ||
                        query.topic == CampusTopic.equivalence ||
                        query.semester == null ||
                        r['semester'] == query.semester),
              )
              .toList()
            ..sort((a, b) {
              final order = rank(a).compareTo(rank(b));
              return order != 0
                  ? order
                  : DateTime.parse(byId[b['period_id']]!['starts_at'])
                        .compareTo(
                          DateTime.parse(byId[a['period_id']]!['starts_at']),
                        );
            });
      if (candidates.isNotEmpty) {
        final registration = candidates.first;
        final period = registration['period_id'] as String;
        data['registration'] = registration;
        data['period'] = byId[period];
        if ([CampusTopic.krs, CampusTopic.schedule].contains(query.topic)) {
          data['krs'] = (await read(
            'm2_krs',
            filters: {'user_id': owner, 'period_id': period},
          )).firstOrNull;
          final items = await read(
            'm2_krs_items',
            filters: {'user_id': owner, 'period_id': period},
          );
          data['krs_item_count'] = items.length;
          final ids = items.map((v) => v['offering_id'] as String).toList();
          data['offerings'] = await read(
            'm2_offerings',
            inColumn: 'id',
            ids: ids,
          );
          data['courses'] = await read(
            'm2_courses',
            filters: {'curriculum': registration['curriculum']},
          );
          if (query.topic == CampusTopic.schedule &&
              (data['krs'] as Map?)?['status'] == 'approved') {
            // Server projection enforces ownership/publication and masks future
            // realization columns. Never fall back to direct table SELECT.
            data['events'] = rows(
              await rpc('m2_schedule', {'p_period': period}),
            );
          }
        }
        if (query.topic == CampusTopic.payments) {
          final invoices = await read(
            'm2_invoices',
            filters: {'user_id': owner, 'period_id': period},
          );
          final installments = await read(
            'm2_installments',
            inColumn: 'invoice_id',
            ids: invoices.map((v) => v['id'] as String).toList(),
          );
          final ids = installments.map((v) => v['id'] as String).toList();
          data.addAll({
            'invoices': invoices,
            'installments': installments,
            'allocations': await read(
              'm2_allocations',
              inColumn: 'installment_id',
              ids: ids,
            ),
            'payments': await read(
              'm2_payments',
              inColumn: 'installment_id',
              ids: ids,
            ),
          });
        }
      }
      if (query.topic == CampusTopic.equivalence) {
        data['equivalences'] = await read(
          'm2_equivalences',
          filters: {'user_id': owner},
        );
      }
    }
    final referenceEquivalence =
        query.topic == CampusTopic.equivalence &&
        RegExp(r'kurikulum|relasi|pemetaan').hasMatch(query.text);
    if (query.topic == CampusTopic.curriculum || referenceEquivalence) {
      final year =
          query.year ??
          int.tryParse(
            '${(data['registration'] as Map?)?['curriculum'] ?? ''}',
          );
      if (year != null || referenceEquivalence) {
        final catalog = await rpc('m2_reference_catalog', {
          'p_year': referenceEquivalence ? null : year,
          'p_program': profile.major ?? 'Teknik Informatika',
        });
        if (catalog is! Map || catalog['reference_only'] != true) {
          throw const ProfileException('Katalog belum terverifikasi.');
        }
        data['catalog'] = Map<String, dynamic>.from(catalog);
        data['catalog_year'] = year;
      }
    }
    // Fail closed on expiry/revocation during multi-query reads. Never cache a snapshot.
    if (await rpc('profile_session_status') == null) {
      throw const ProfileException('Sesi berakhir. Masuk ulang.');
    }
    operation.check();
    return CampusData(profile, now, data);
  }
}
