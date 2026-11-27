import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../shared/pixel_widgets.dart';
import 'academic_repository.dart';

// Date-only values below are WIB wall dates encoded as UTC, never device dates.
DateTime scheduleDate(DateTime instant) {
  final local = wib(instant);
  return DateTime.utc(local.year, local.month, local.day);
}

DateTime scheduleWeek(DateTime instant) {
  final date = scheduleDate(instant);
  return date.subtract(Duration(days: date.weekday - 1));
}

/// Calendar markers use published timestamps, not invented teaching sessions.
List<Json> academicCalendarItems(AcademicSnapshot snapshot) => [
  ...snapshot.events,
  for (final marker in const {
    'starts_at': 'Awal semester',
    'ends_at': 'Akhir semester',
    'registration_opens': 'Registrasi dibuka',
    'registration_closes': 'Registrasi ditutup',
    'krs_opens': 'KRS dibuka',
    'krs_closes': 'KRS ditutup',
  }.entries)
    if (snapshot.period[marker.key] != null)
      {
        'id': 'academic-${snapshot.periodId}-${marker.key}',
        'kind': 'academic',
        'title': marker.value,
        'starts_at': snapshot.period[marker.key],
      },
];

bool calendarItemOnDate(Json item, DateTime date) {
  final from = wib(DateTime.parse(item['starts_at']));
  if (item['kind'] == 'academic') {
    return DateTime.utc(from.year, from.month, from.day) == date;
  }
  final to = wib(DateTime.parse(item['ends_at']));
  return from.isBefore(date.add(const Duration(days: 1))) && to.isAfter(date);
}

String _date(DateTime date) => '${date.day}/${date.month}/${date.year}';
String _clock(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

bool recordedRealization(Json event, DateTime now) {
  final recorded = DateTime.tryParse('${event['realized_at']}');
  return event['realization']?.toString().trim().isNotEmpty == true &&
      recorded != null &&
      !recorded.isAfter(now);
}

String scheduleStatus(Json event, DateTime now) {
  if (event['cancelled'] == true) return 'Dibatalkan';
  if (recordedRealization(event, now)) return 'Realisasi tercatat';
  if (!DateTime.parse(event['ends_at']).isAfter(now)) {
    return 'Lewat · realisasi belum tercatat';
  }
  if (!DateTime.parse(event['starts_at']).isAfter(now)) {
    return 'Sedang berlangsung · realisasi belum tercatat';
  }
  return 'Terjadwal';
}

/// A day-clipped interval. Midnight-spanning classes remain visible on both days.
class ScheduleBlock {
  ScheduleBlock(this.event, this.day, this.start, this.end);
  final Json event;
  final int day, start, end;
  int lane = 0;
}

List<ScheduleBlock> scheduleBlocks(List<Json> events, DateTime monday) {
  final blocks = <ScheduleBlock>[];
  for (var day = 0; day < 7; day++) {
    final start = monday.add(Duration(days: day));
    final end = start.add(const Duration(days: 1));
    final daily = <ScheduleBlock>[];
    for (final event in events.where((e) => e['kind'] == 'class')) {
      final from = wib(DateTime.parse(event['starts_at']));
      final to = wib(DateTime.parse(event['ends_at']));
      if (!from.isBefore(end) || !to.isAfter(start)) continue;
      daily.add(
        ScheduleBlock(
          event,
          day,
          math.max(0, from.difference(start).inMinutes),
          math.min(1440, to.difference(start).inMinutes),
        ),
      );
    }
    daily.sort((a, b) => a.start.compareTo(b.start));
    final laneEnds = <int>[];
    for (final block in daily) {
      var lane = laneEnds.indexWhere((end) => end <= block.start);
      if (lane < 0) {
        lane = laneEnds.length;
        laneEnds.add(block.end);
      } else {
        laneEnds[lane] = block.end;
      }
      block.lane = lane;
    }
    blocks.addAll(daily);
  }
  return blocks;
}

class AcademicScheduleView extends StatefulWidget {
  const AcademicScheduleView({
    super.key,
    required this.snapshot,
    required this.view,
    required this.onExport,
  });
  final AcademicSnapshot snapshot;
  final String view;
  final ValueChanged<Json> onExport;

  @override
  State<AcademicScheduleView> createState() => _AcademicScheduleViewState();
}

class _AcademicScheduleViewState extends State<AcademicScheduleView> {
  DateTime? _week, _day;
  DateTime? _month, _calendarDay;
  bool _monthOpened = false;
  String _exam = 'UTS';
  final _horizontal = ScrollController();
  final _monthScroll = ScrollController();
  AcademicSnapshot get s => widget.snapshot;

  @override
  void dispose() {
    _horizontal.dispose();
    _monthScroll.dispose();
    super.dispose();
  }

  Widget _panel(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: PixelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTheme.sectionTitle),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );

  Widget _status(Json event) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      scheduleStatus(event, s.now),
      style: TextStyle(
        fontWeight: FontWeight.bold,
        color: event['cancelled'] == true ? AppTheme.red : AppTheme.blue,
      ),
    ),
  );

  List<Widget> _details(Json e) => [
    Text('${academicTime(e['starts_at'])} – ${academicTime(e['ends_at'])}'),
    const SizedBox(height: 8),
    Text('Kelas: ${e['class_code'] ?? 'Belum ditetapkan'}'),
    Text('Dosen: ${e['lecturer'] ?? 'Belum ditetapkan'}'),
    Text('Ruangan: ${e['room'] ?? 'Belum ditetapkan'}'),
    Text('Metode: ${e['mode'] ?? 'Belum ditetapkan'}'),
    _status(e),
    Text('Rencana: ${e['plan'] ?? 'Belum tersedia'}'),
    Text(
      'Realisasi: ${recordedRealization(e, s.now) ? e['realization'] : 'Belum tercatat'}',
    ),
    if (recordedRealization(e, s.now))
      Text('Dicatat: ${academicTime(e['realized_at'])}'),
    if (e['change_reason'] != null) Text('Perubahan: ${e['change_reason']}'),
    if (e['cancelled'] != true && DateTime.parse(e['starts_at']).isAfter(s.now))
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: OutlinedButton(
          onPressed: () => widget.onExport(e),
          child: const Text('Tambah ke Kalender'),
        ),
      ),
  ];

  String _title(Json e) => '${e['course_code']} · ${e['title']}';

  Future<void> _open(Json event) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('${_title(event)} · Pertemuan ${event['meeting']}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          // Export stays on the page, so its refresh cannot leave a stale dialog.
          children: [
            Text(
              '${academicTime(event['starts_at'])} – ${academicTime(event['ends_at'])}',
            ),
            Text('${event['class_code']} · ${event['lecturer']}'),
            Text('${event['room']} · ${event['mode']}'),
            _status(event),
            Text('Rencana: ${event['plan'] ?? 'Belum tersedia'}'),
            Text(
              'Realisasi: ${recordedRealization(event, s.now) ? event['realization'] : 'Belum tercatat'}',
            ),
            if (event['change_reason'] != null)
              Text('Perubahan: ${event['change_reason']}'),
            Text('Status saat dimuat: ${academicTime(s.data['server_now'])}'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );

  Widget _weekly() {
    final monday = _week ?? scheduleWeek(s.now);
    final blocks = scheduleBlocks(s.events, monday);
    return _panel('Jadwal mingguan', [
      Text(
        '${_date(monday)} – ${_date(monday.add(const Duration(days: 6)))} · WIB',
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: () => setState(
              () => _week = monday.subtract(const Duration(days: 7)),
            ),
            icon: const Icon(Icons.chevron_left),
            label: const Text('Pekan sebelumnya'),
          ),
          TextButton(
            onPressed: () => setState(() => _week = null),
            child: const Text('Pekan ini'),
          ),
          OutlinedButton.icon(
            onPressed: () =>
                setState(() => _week = monday.add(const Duration(days: 7))),
            icon: const Icon(Icons.chevron_right),
            label: const Text('Pekan berikutnya'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (blocks.isEmpty)
        const Text(
          'Tidak ada kelas pada pekan ini. Pilih pekan lain atau buka UTS/UAS.',
        )
      else ...[
        const Text(
          'Geser mendatar untuk hari lainnya. Ketuk blok untuk rincian. Jadwal yang bertumpuk ditampilkan berdampingan.',
        ),
        const SizedBox(height: 12),
        _grid(monday, blocks),
      ],
    ]);
  }

  Widget _grid(DateTime monday, List<ScheduleBlock> blocks) {
    final firstHour = blocks.map((b) => b.start ~/ 60).reduce(math.min);
    final lastHour = blocks.map((b) => (b.end / 60).ceil()).reduce(math.max);
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    final hourHeight = 92.0 * math.max(1, scale);
    final gutter = 62.0 * math.max(1, scale);
    final headerHeight = 60.0 * math.max(1, scale);
    final lanes = List.generate(
      7,
      (d) => blocks
          .where((b) => b.day == d)
          .fold<int>(1, (count, b) => math.max(count, b.lane + 1)),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final laneWidth = math.max(
          (constraints.maxWidth >= 900 ? 140.0 : 164.0) * math.max(1, scale),
          (constraints.maxWidth - gutter) / lanes.reduce((a, b) => a + b),
        );
        final offsets = <double>[gutter];
        for (final count in lanes) {
          offsets.add(offsets.last + count * laneWidth);
        }
        final height = (lastHour - firstHour) * hourHeight;
        return Scrollbar(
          controller: _horizontal,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _horizontal,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 16),
            child: SizedBox(
              key: const ValueKey('weekly-grid'),
              width: offsets.last,
              height: headerHeight + height + 24,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 8,
                    child: Text('WIB', style: AppTheme.sectionTitle),
                  ),
                  for (var d = 0; d < 7; d++)
                    Positioned(
                      left: offsets[d],
                      top: 0,
                      width: lanes[d] * laneWidth,
                      height: headerHeight + height,
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: AppTheme.muted.withValues(alpha: .25),
                            ),
                          ),
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            width: double.infinity,
                            height: headerHeight,
                            color:
                                monday.add(Duration(days: d)) ==
                                    scheduleDate(s.now)
                                ? AppTheme.blue.withValues(alpha: .12)
                                : AppTheme.paper,
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              '${const ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'][d]}\n${_date(monday.add(Duration(days: d)))}',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ),
                  for (var hour = firstHour; hour <= lastHour; hour++) ...[
                    Positioned(
                      left: 0,
                      top: headerHeight + (hour - firstHour) * hourHeight,
                      child: Text(
                        _clock(hour * 60),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    Positioned(
                      left: gutter,
                      right: 0,
                      top: headerHeight + (hour - firstHour) * hourHeight,
                      child: const Divider(height: 1),
                    ),
                  ],
                  for (final block in blocks)
                    Positioned(
                      key: ValueKey('block-${block.event['id']}-${block.day}'),
                      left: offsets[block.day] + block.lane * laneWidth + 3,
                      top:
                          headerHeight +
                          (block.start / 60 - firstHour) * hourHeight,
                      width: laneWidth - 6,
                      height: math.max(
                        1,
                        (block.end - block.start) / 60 * hourHeight - 2,
                      ),
                      child: Material(
                        color: block.event['cancelled'] == true
                            ? const Color(0xFFFCECEF)
                            : const Color(0xFFE3EFFA),
                        shape: Border(
                          left: BorderSide(
                            width: 3,
                            color: block.event['cancelled'] == true
                                ? AppTheme.red
                                : AppTheme.blue,
                          ),
                        ),
                        child: InkWell(
                          onTap: () => _open(block.event),
                          child: Semantics(
                            label:
                                '${_title(block.event)}, ${academicTime(block.event['starts_at'])}, ${scheduleStatus(block.event, s.now)}',
                            button: true,
                            child: _blockContent(block, scale),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _blockContent(ScheduleBlock block, double scale) => LayoutBuilder(
    builder: (context, constraints) {
      // Keep whole lines inside the true duration; a tap exposes every detail.
      final lines = ((constraints.maxHeight - 16) / (18 * scale)).floor();
      Widget line(String text, {int count = 1, bool bold = false}) => Text(
        text,
        maxLines: count,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          height: 1.5,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          color: bold ? AppTheme.blue : AppTheme.ink,
        ),
      );
      return Tooltip(
        message:
            '${_title(block.event)} · ${scheduleStatus(block.event, s.now)}',
        child: Padding(
          padding: EdgeInsets.all(lines < 1 ? 0 : 8),
          child: lines < 1
              ? FittedBox(
                  alignment: Alignment.topLeft,
                  fit: BoxFit.scaleDown,
                  child: Text('${block.event['course_code']}'),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    line(
                      '${_clock(block.start)}–${_clock(block.end)}',
                      bold: true,
                    ),
                    if (lines >= 2)
                      line(_title(block.event), count: lines >= 3 ? 2 : 1),
                    if (lines >= 4)
                      line(
                        'P${block.event['meeting']} · ${block.event['class_code']}',
                      ),
                    if (lines >= 5) line('${block.event['room']}'),
                    if (lines >= 6)
                      line(
                        scheduleStatus(block.event, s.now),
                        count: lines >= 7 ? 2 : 1,
                      ),
                  ],
                ),
        ),
      );
    },
  );

  bool _onDay(Json e, DateTime date) {
    final start = wib(DateTime.parse(e['starts_at']));
    final end = wib(DateTime.parse(e['ends_at']));
    return start.isBefore(date.add(const Duration(days: 1))) &&
        end.isAfter(date);
  }

  Future<void> _pickDay(List<Json> classes) async {
    final dates = [
      scheduleDate(s.now),
      ?_day,
      ...classes.map((e) => scheduleDate(DateTime.parse(e['starts_at']))),
      ...classes.map((e) => scheduleDate(DateTime.parse(e['ends_at']))),
    ]..sort();
    final chosen = await showDatePicker(
      context: context,
      initialDate: _day ?? scheduleDate(s.now),
      currentDate: scheduleDate(s.now),
      firstDate: dates.first,
      lastDate: dates.last,
    );
    if (chosen != null && mounted) {
      setState(
        () => _day = DateTime.utc(chosen.year, chosen.month, chosen.day),
      );
    }
  }

  Widget _daily() {
    final classes = s.events.where((e) => e['kind'] == 'class').toList()
      ..sort(
        (a, b) =>
            DateTime.parse(a['starts_at'])
                .compareTo(DateTime.parse(b['starts_at'])),
      );
    final groups = <String, List<Json>>{};
    for (final event in classes.where(
      (e) => _day == null || _onDay(e, _day!),
    )) {
      final key =
          '${event['offering_id'] ?? '${event['course_code']}:${event['class_code']}'}';
      groups.putIfAbsent(key, () => []).add(event);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _panel('Jadwal harian', [
          const Text(
            'Daftar pertemuan 1–14 per mata kuliah, sesuai jadwal yang telah diterbitkan.',
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Semua pertemuan'),
                selected: _day == null,
                onSelected: (_) => setState(() => _day = null),
              ),
              ChoiceChip(
                label: const Text('Hari ini'),
                selected: _day == scheduleDate(s.now),
                onSelected: (_) => setState(() => _day = scheduleDate(s.now)),
              ),
              OutlinedButton.icon(
                onPressed: () => _pickDay(classes),
                icon: const Icon(Icons.date_range),
                label: const Text('Pilih tanggal'),
              ),
            ],
          ),
          if (_day != null) Text('Tanggal ${_date(_day!)} · WIB'),
          const SizedBox(height: 8),
          Text(
            '${groups.length} kelas ditampilkan. Realisasi tercatat bukan bukti kehadiran mahasiswa.',
          ),
          if (groups.isEmpty)
            const Text('Tidak ada pertemuan pada pilihan ini.'),
        ]),
        for (final entry in groups.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: PixelPanel(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                key: PageStorageKey(
                  'course-${s.periodId}-${entry.key}-${_day ?? 'all'}',
                ),
                title: Text(
                  _title(entry.value.first),
                  style: AppTheme.sectionTitle,
                ),
                subtitle: Text(
                  'Kelas ${entry.value.first['class_code']}\n${entry.value.length} sesi pada pilihan ini · ${entry.value.where((e) => e['cancelled'] != true && recordedRealization(e, s.now)).length} realisasi tercatat',
                ),
                childrenPadding: const EdgeInsets.all(12),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final event in entry.value) ...[
                    const Divider(),
                    Text(
                      'Pertemuan ${event['meeting']}',
                      style: AppTheme.sectionTitle,
                    ),
                    ..._details(event),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _exams() {
    final events =
        s.events.where((e) => e['kind'] == _exam.toLowerCase()).toList()..sort(
          (a, b) =>
              DateTime.parse(a['starts_at'])
                  .compareTo(DateTime.parse(b['starts_at'])),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _panel('Jadwal ujian', [
          Wrap(
            spacing: 8,
            children: [
              for (final exam in ['UTS', 'UAS'])
                ChoiceChip(
                  label: Text(exam),
                  selected: _exam == exam,
                  onSelected: (_) => setState(() => _exam = exam),
                ),
            ],
          ),
          if (events.isEmpty) Text('Jadwal $_exam belum tersedia.'),
        ]),
        for (final event in events)
          _panel('$_exam · ${_title(event)}', _details(event)),
      ],
    );
  }

  void _revealCalendarDate(DateTime date) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_monthScroll.hasClients) return;
      final position = _monthScroll.position;
      final width = position.viewportDimension + position.maxScrollExtent;
      final offset =
          (date.weekday - .5) * width / 7 - position.viewportDimension / 2;
      _monthScroll.jumpTo(offset.clamp(0.0, position.maxScrollExtent));
    });
  }

  Widget _monthly() {
    final today = scheduleDate(s.now);
    final month = _month ?? DateTime.utc(today.year, today.month);
    final selected = _calendarDay ?? today;
    if (!_monthOpened) {
      _monthOpened = true;
      _revealCalendarDate(selected);
    }
    final items = academicCalendarItems(s);
    final days = DateTime.utc(month.year, month.month + 1, 0).day;
    final offset = month.weekday - 1;
    final count = ((offset + days) / 7).ceil() * 7;
    final selectedItems =
        items.where((e) => calendarItemOnDate(e, selected)).toList()..sort(
          (a, b) =>
              DateTime.parse(a['starts_at'])
                  .compareTo(DateTime.parse(b['starts_at'])),
        );
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    void move(int delta) => setState(() {
      _month = DateTime.utc(month.year, month.month + delta);
      _calendarDay = _month;
      _revealCalendarDate(_calendarDay!);
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _panel('Kalender bulanan', [
          Text(
            '${months[month.month - 1]} ${month.year} · WIB',
            style: AppTheme.sectionTitle,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => move(-1),
                icon: const Icon(Icons.chevron_left),
                label: const Text('Bulan sebelumnya'),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _month = null;
                  _calendarDay = null;
                  _revealCalendarDate(today);
                }),
                child: const Text('Hari ini'),
              ),
              OutlinedButton.icon(
                onPressed: () => move(1),
                icon: const Icon(Icons.chevron_right),
                label: const Text('Bulan berikutnya'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Pilih tanggal untuk rincian. Angka kegiatan mencakup jadwal batal; statusnya tetap ditampilkan.',
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
              final width = math.max(
                constraints.maxWidth,
                7 * 48.0 * math.max(1, scale / 1.5),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (width > constraints.maxWidth)
                    const Text('Geser mendatar untuk semua tanggal.'),
                  Scrollbar(
                    controller: _monthScroll,
                    thumbVisibility: width > constraints.maxWidth,
                    child: SingleChildScrollView(
                      controller: _monthScroll,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SizedBox(
                        width: width,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                for (final name in [
                                  'Sen',
                                  'Sel',
                                  'Rab',
                                  'Kam',
                                  'Jum',
                                  'Sab',
                                  'Min',
                                ])
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Text(
                                        name,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            GridView.builder(
                              key: const ValueKey('monthly-grid'),
                              primary: false,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: count,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 7,
                                    mainAxisExtent: 64 * math.max(1, scale),
                                  ),
                              itemBuilder: (context, index) {
                                final number = index - offset + 1;
                                if (number < 1 || number > days) {
                                  return const SizedBox();
                                }
                                final date = DateTime.utc(
                                  month.year,
                                  month.month,
                                  number,
                                );
                                final activities = items
                                    .where((e) => calendarItemOnDate(e, date))
                                    .toList();
                                return Semantics(
                                  label:
                                      '${_date(date)}, ${activities.length} kegiatan${date == today ? ', hari ini' : ''}',
                                  selected: date == selected,
                                  button: true,
                                  child: Padding(
                                    padding: const EdgeInsets.all(2),
                                    child: Material(
                                      color: date == selected
                                          ? AppTheme.blue
                                          : date == today
                                          ? AppTheme.paper
                                          : Colors.white,
                                      shape: Border.all(
                                        color: date == today
                                            ? AppTheme.red
                                            : AppTheme.muted.withValues(
                                                alpha: .3,
                                              ),
                                        width: date == today ? 2 : 1,
                                      ),
                                      child: InkWell(
                                        key: ValueKey(
                                          'calendar-day-${date.toIso8601String()}',
                                        ),
                                        onTap: () =>
                                            setState(() => _calendarDay = date),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              '$number',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: date == selected
                                                    ? Colors.white
                                                    : AppTheme.ink,
                                              ),
                                            ),
                                            if (activities.isNotEmpty)
                                              Text(
                                                '• ${activities.length}',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: date == selected
                                                      ? Colors.white
                                                      : AppTheme.blue,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const Text(
            'Bingkai merah: hari ini · Biru: tanggal dipilih · • jumlah kegiatan',
          ),
        ]),
        if (s.events.any(
          (e) => e['cancelled'] == true || (e['revision'] as num? ?? 1) > 1,
        ))
          _panel('Perubahan jadwal', [
            const Text(
              'Jadwal pernah diubah atau dibatalkan. Periksa rincian terbaru; perbarui atau hapus acara lama di kalender perangkat. Ekspor ulang tidak menjamin penggantian salinan lama.',
            ),
          ]),
        _panel('Kegiatan ${_date(selected)}', [
          if (selectedItems.isEmpty)
            const Text('Tidak ada kegiatan pada tanggal ini.'),
          for (final event in selectedItems) ...[
            Text(
              event['kind'] == 'academic'
                  ? event['title']
                  : '${event['kind'] == 'class' ? 'Pertemuan ${event['meeting']}' : (event['kind'] as String).toUpperCase()} · ${_title(event)}',
              style: AppTheme.sectionTitle,
            ),
            const SizedBox(height: 8),
            if (event['kind'] == 'academic') ...[
              Text(academicTime(event['starts_at'])),
              const Text(
                'Tanggal akademik periode terpilih, bukan status aktivasi mahasiswa.',
              ),
            ] else
              ..._details(event),
            const Divider(height: 24),
          ],
        ]),
        _panel('Kalender perangkat & pengingat', [
          const Text(
            'Pilih acara mendatang lalu Tambah ke Kalender. Android membuka formulir kalender; simpan acara dan pilih pengingat di sana. Jika tidak tersedia, gunakan file .ics. Di web/PC, impor file melalui menu Impor Google Calendar atau kalender kompatibel.',
          ),
          const SizedBox(height: 8),
          const Text(
            'File .ics tidak mengatur alarm otomatis. Periksa pengingat setelah impor; bunyinya bergantung aplikasi dan izin perangkat. Pengingat SIAKAD tersedia di pusat notifikasi saat data dimuat/diperbarui, bukan push saat aplikasi tertutup.',
          ),
          const SizedBox(height: 8),
          const Text(
            'Kalender eksternal adalah salinan satu arah. Perubahan/pembatalan jadwal atau kewajiban selesai memerlukan pembaruan/penghapusan salinan lama secara manual.',
          ),
        ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => switch (widget.view) {
    'Mingguan' => _weekly(),
    'UTS/UAS' => _exams(),
    'Kalender' => _monthly(),
    _ => _daily(),
  };
}
