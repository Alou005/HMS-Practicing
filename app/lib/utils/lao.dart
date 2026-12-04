// ເຄື່ອງມືຈັດຮູບແບບວັນທີ ແລະ ຂໍ້ຄວາມເປັນພາສາລາວ
import 'package:flutter/material.dart';

const laoMonths = [
  'ມັງກອນ', 'ກຸມພາ', 'ມີນາ', 'ເມສາ', 'ພຶດສະພາ', 'ມິຖຸນາ',
  'ກໍລະກົດ', 'ສິງຫາ', 'ກັນຍາ', 'ຕຸລາ', 'ພະຈິກ', 'ທັນວາ',
];
const laoMonthsShort = ['ມ.ກ', 'ກ.ພ', 'ມ.ນ', 'ມ.ສ', 'ພ.ພ', 'ມິ.ຖ', 'ກ.ລ', 'ສ.ຫ', 'ກ.ຍ', 'ຕ.ລ', 'ພ.ຈ', 'ທ.ວ'];
const laoWeekdays = ['ວັນຈັນ', 'ວັນອັງຄານ', 'ວັນພຸດ', 'ວັນພະຫັດ', 'ວັນສຸກ', 'ວັນເສົາ', 'ວັນອາທິດ'];
const laoWeekdaysShort = ['ຈ', 'ອ', 'ພ', 'ພຫ', 'ສ', 'ສ', 'ອາ'];

String laoDate(DateTime d, {bool weekday = false}) {
  final s = '${d.day} ${laoMonths[d.month - 1]} ${d.year}';
  return weekday ? '${laoWeekdays[d.weekday - 1]}, $s' : s;
}

String laoShortDate(DateTime d) => '${d.day} ${laoMonths[d.month - 1]}';

DateTime parseDate(String s) {
  final p = s.split('T').first.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String formatDuration(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

String minutesText(int seconds) {
  final m = (seconds / 60).round();
  return m <= 0 ? '< 1 ນາທີ' : '$m ນາທີ';
}

TimeOfDay parseTime(String? s, TimeOfDay fallback) {
  if (s == null || s.isEmpty) return fallback;
  final p = s.split(':');
  return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
}

String timeToSql(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';

String timeText(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

const categoryLabels = {
  'warmup': 'ວອມສຽງ',
  'breathing': 'ຫາຍໃຈ',
  'scale': 'Pitch / Scale',
  'diction': 'ການອອກສຽງ',
  'song': 'ເພງ',
  'cooldown': 'ຄູນດາວ',
};

const categoryEmoji = {
  'warmup': '🔥',
  'breathing': '🌬️',
  'scale': '🎼',
  'diction': '👄',
  'song': '🎵',
  'cooldown': '🧘',
};

/// ແປງຂໍ້ຜິດພາດຈາກ Server ເປັນພາສາລາວທີ່ເຂົ້າໃຈງ່າຍ
String friendlyError(Object e) {
  final s = e.toString();
  if (s.contains('Invalid login credentials')) return 'ຊື່ຜູ້ໃຊ້ ຫຼື ລະຫັດຜ່ານບໍ່ຖືກຕ້ອງ';
  if (s.contains('not_complete')) return 'ຍັງເບິ່ງຄລິບບໍ່ຄົບ — ກະລຸນາເຮັດຕາມຄລິບໃຫ້ຈົບກ່ອນ';
  if (s.contains('no_exercises')) return 'ມື້ນີ້ຍັງບໍ່ມີຄລິບຝຶກ — ກະລຸນາແຈ້ງ Admin';
  if (s.contains('inactive_user')) return 'ບັນຊີນີ້ຖືກປິດໃຊ້ງານ — ກະລຸນາຕິດຕໍ່ Admin';
  if (s.contains('admin_only')) return 'ສະເພາະ Admin ເທົ່ານັ້ນ';
  if (s.contains('username_taken')) return 'ຊື່ຜູ້ໃຊ້ນີ້ມີຄົນໃຊ້ແລ້ວ';
  if (s.contains('invalid_username')) return 'ຊື່ຜູ້ໃຊ້ຕ້ອງເປັນ a-z, 0-9 ຫຼື . _ - (3-30 ຕົວ)';
  if (s.contains('password_too_short')) return 'ລະຫັດຜ່ານຕ້ອງມີຢ່າງໜ້ອຍ 6 ຕົວ';
  if (s.contains('cannot_demote_self') || s.contains('cannot_delete_self')) {
    return 'ບໍ່ສາມາດປ່ຽນ ຫຼື ລຶບບັນຊີຂອງຕົນເອງໄດ້';
  }
  if (s.contains('signup_disabled')) return 'ຕອນນີ້ປິດການສະໝັກບັນຊີໃໝ່ — ກະລຸນາຕິດຕໍ່ Admin';
  if (s.contains('wrong_code')) return 'ລະຫັດວົງບໍ່ຖືກຕ້ອງ — ກະລຸນາຖາມ Admin';
  if (s.contains('display_name_required')) return 'ກະລຸນາໃສ່ຊື່ທີ່ສະແດງ';
  if (s.contains('too_many_requests')) return 'ລອງຫຼາຍເທື່ອເກີນໄປ — ກະລຸນາລໍຖ້າ 10 ນາທີແລ້ວລອງໃໝ່';
  if (s.contains('function_error_404')) return 'Server ຍັງບໍ່ພ້ອມ (ຍັງບໍ່ໄດ້ Deploy function signup)';
  if (s.contains('not_practiced_yet')) return 'ໝູ່ຄົນນີ້ຍັງບໍ່ທັນຊ້ອມມື້ນີ້';
  if (s.contains('Bucket not found')) return 'Server ຍັງບໍ່ພ້ອມ (ຍັງບໍ່ໄດ້ແລ່ນ 004_avatars.sql)';
  if (s.contains('exceeded the maximum allowed size') || s.contains('Payload too large')) {
    return 'ຮູບໃຫຍ່ເກີນໄປ — ກະລຸນາເລືອກຮູບອື່ນ';
  }
  if (s.contains('mime type') || s.contains('invalid_mime_type')) return 'ຮອງຮັບສະເພາະໄຟລ໌ຮູບ JPG, PNG ຫຼື WEBP';
  if (s.contains('profiles_avatar_url_check')) return 'ລິ້ງຮູບບໍ່ຖືກຕ້ອງ';
  if (s.contains('SocketException') || s.contains('Failed host lookup') || s.contains('ClientException')) {
    return 'ເຊື່ອມຕໍ່ອິນເຕີເນັດບໍ່ໄດ້ — ກະລຸນາກວດເນັດແລ້ວລອງໃໝ່';
  }
  return 'ເກີດຂໍ້ຜິດພາດ: ${s.length > 160 ? s.substring(0, 160) : s}';
}

void showSnack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? const Color(0xFFE5484D) : null,
      behavior: SnackBarBehavior.floating,
    ));
}

/// ດຶງ YouTube ID ຈາກລິ້ງຫຼາຍຮູບແບບ
String? extractYoutubeId(String input) {
  final s = input.trim();
  if (RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(s)) return s;
  final patterns = [
    RegExp(r'youtu\.be/([A-Za-z0-9_-]{11})'),
    RegExp(r'[?&]v=([A-Za-z0-9_-]{11})'),
    RegExp(r'/(?:embed|shorts|live|v)/([A-Za-z0-9_-]{11})'),
  ];
  for (final p in patterns) {
    final m = p.firstMatch(s);
    if (m != null) return m.group(1);
  }
  return null;
}
