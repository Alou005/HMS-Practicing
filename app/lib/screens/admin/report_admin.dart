import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models.dart';
import '../../services/api.dart';
import '../../theme.dart';
import '../../utils/lao.dart';

/// ລາຍງານການຊ້ອມ + Export ເປັນໄຟລ໌ເປີດໃນ Excel ໄດ້
class ReportAdmin extends StatefulWidget {
  const ReportAdmin({super.key});

  @override
  State<ReportAdmin> createState() => _ReportAdminState();
}

class _ReportAdminState extends State<ReportAdmin> {
  String _preset = 'week';
  late DateTime _from, _to;
  List<ReportRow> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _applyPreset('week');
  }

  void _applyPreset(String p) {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    switch (p) {
      case 'week':
        _from = today.subtract(Duration(days: today.weekday - 1));
        _to = _from.add(const Duration(days: 6));
      case 'lastweek':
        _from = today.subtract(Duration(days: today.weekday - 1 + 7));
        _to = _from.add(const Duration(days: 6));
      case 'month':
        _from = DateTime(today.year, today.month, 1);
        _to = DateTime(today.year, today.month + 1, 0);
      case 'lastmonth':
        _from = DateTime(today.year, today.month - 1, 1);
        _to = DateTime(today.year, today.month, 0);
    }
    _preset = p;
    _load();
  }

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2025),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (r == null) return;
    setState(() {
      _from = r.start;
      _to = r.end;
      _preset = 'custom';
    });
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await Api.report(_from, _to);
      if (mounted) setState(() => _rows = r);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _csvCell(Object? v) {
    final s = (v ?? '').toString();
    return '"${s.replaceAll('"', '""')}"';
  }

  Future<void> _export() async {
    final lines = <String>[
      [
        'ຊື່', 'ຊື່ຜູ້ໃຊ້', 'ມື້ທີ່ຊ້ອມ', 'ມື້ທັງໝົດ', 'ອັດຕາ (%)', 'ຄະແນນ',
        'Streak ປັດຈຸບັນ', 'Streak ສູງສຸດ', 'ໃຊ້ Freeze', 'ຊ້ອມຫຼ້າສຸດ',
      ].map(_csvCell).join(','),
      for (final r in _rows)
        [
          r.displayName, r.username, r.daysPracticed, r.possibleDays, r.rate, r.points,
          r.currentStreak, r.bestStreak, r.freezesUsed, r.lastPractice ?? '-',
        ].map(_csvCell).join(','),
    ];
    // BOM ເພື່ອໃຫ້ Excel ອ່ານພາສາລາວຖືກຕ້ອງ
    final content = '﻿${lines.join('\r\n')}';
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/HMS_report_${isoDate(_from)}_${isoDate(_to)}.csv');
      await file.writeAsBytes(utf8.encode(content));
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'text/csv')],
        subject: 'ລາຍງານການຊ້ອມ HMS ${laoShortDate(_from)} - ${laoShortDate(_to)}',
      );
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final avg = _rows.isEmpty ? 0 : (_rows.fold<int>(0, (a, r) => a + r.rate) / _rows.length).round();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final p in const [
            ('week', 'ອາທິດນີ້'),
            ('lastweek', 'ອາທິດແລ້ວ'),
            ('month', 'ເດືອນນີ້'),
            ('lastmonth', 'ເດືອນແລ້ວ'),
          ])
            ChoiceChip(label: Text(p.$2), selected: _preset == p.$1, onSelected: (_) => _applyPreset(p.$1)),
          ActionChip(avatar: const Icon(Icons.date_range, size: 18), label: const Text('ເລືອກເອງ'), onPressed: _pickRange),
        ]),
        const SizedBox(height: 10),
        Text('${laoDate(_from)} – ${laoDate(_to)}', style: t.titleSmall),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$avg%', style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w900, color: HmsColors.primary)),
                  const Text('ອັດຕາຊ້ອມສະເລ່ຍ'),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: _rows.isEmpty ? null : _export,
            icon: const Icon(Icons.file_download),
            label: const Text('Export Excel'),
          ),
        ]),
        const SizedBox(height: 10),
        if (_loading)
          const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()))
        else
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 18,
                columns: const [
                  DataColumn(label: Text('ຊື່')),
                  DataColumn(label: Text('ຊ້ອມ'), numeric: true),
                  DataColumn(label: Text('%'), numeric: true),
                  DataColumn(label: Text('⭐'), numeric: true),
                  DataColumn(label: Text('🔥'), numeric: true),
                  DataColumn(label: Text('🧊'), numeric: true),
                  DataColumn(label: Text('ຫຼ້າສຸດ')),
                ],
                rows: [
                  for (final r in _rows)
                    DataRow(cells: [
                      DataCell(Text(r.displayName)),
                      DataCell(Text('${r.daysPracticed}/${r.possibleDays}')),
                      DataCell(Text('${r.rate}',
                          style: TextStyle(
                              color: r.rate >= 80 ? HmsColors.success : (r.rate < 50 ? HmsColors.danger : null),
                              fontWeight: FontWeight.w700))),
                      DataCell(Text('${r.points}')),
                      DataCell(Text('${r.currentStreak}')),
                      DataCell(Text('${r.freezesUsed}')),
                      DataCell(Text(r.lastPractice == null ? '-' : laoShortDate(parseDate(r.lastPractice!)))),
                    ]),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
