import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models.dart';

class SignupInfo {
  final bool enabled;
  final bool codeRequired;
  const SignupInfo({required this.enabled, required this.codeRequired});
}

/// ທຸກການເອີ້ນ Server ຢູ່ບ່ອນດຽວ
class Api {
  static SupabaseClient get db => Supabase.instance.client;
  static String? get uid => db.auth.currentUser?.id;

  // ---------------- Auth ----------------
  static Future<void> signIn(String usernameOrEmail, String password) async {
    final input = usernameOrEmail.trim().toLowerCase();
    final email = input.contains('@') ? input : '$input@${AppConfig.memberEmailDomain}';
    await db.auth.signInWithPassword(email: email, password: password);
  }

  static Future<void> signOut() => db.auth.signOut();

  /// ກວດວ່າເປີດໃຫ້ສະໝັກ ແລະ ຕ້ອງໃຊ້ລະຫັດວົງ ຫຼື ບໍ່
  static Future<SignupInfo> signupInfo() async {
    final data = await _publicFunction('signup', {'action': 'info'});
    return SignupInfo(
      enabled: data['enabled'] as bool? ?? false,
      codeRequired: data['code_required'] as bool? ?? false,
    );
  }

  /// ສະມາຊິກສ້າງບັນຊີເອງ (Server ກວດລະຫັດວົງ ແລະ ຕັ້ງ role = member ສະເໝີ)
  static Future<void> signUp({
    required String username,
    required String password,
    required String displayName,
    String code = '',
  }) async {
    await _publicFunction('signup', {
      'action': 'signup',
      'username': username,
      'password': password,
      'display_name': displayName,
      'code': code,
    });
  }

  static Future<Map<String, dynamic>> _publicFunction(String name, Map<String, dynamic> body) async {
    try {
      final res = await db.functions.invoke(name, body: body);
      final data = res.data;
      if (data is Map && data['error'] != null) throw Exception(data['error']);
      return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    } on FunctionException catch (e) {
      final d = e.details;
      throw Exception(d is Map && d['error'] != null ? d['error'] : 'function_error_${e.status}');
    }
  }

  static Future<void> changePassword(String newPassword) async {
    await db.auth.updateUser(UserAttributes(password: newPassword));
  }

  // ---------------- Practice ----------------
  static Future<HomeData> home() async {
    final res = await db.rpc('get_home');
    return HomeData.fromJson(Map<String, dynamic>.from(res as Map));
  }

  static Future<CompleteResult> completePractice(Map<String, int> watched) async {
    final res = await db.rpc('complete_practice', params: {'p_watched': watched});
    return CompleteResult.fromJson(Map<String, dynamic>.from(res as Map));
  }

  static Future<void> saveNote(DateTime date, int? mood, String note) async {
    await db.from('practice_notes').upsert({
      'user_id': uid,
      'practice_date': _d(date),
      'mood': mood,
      'note': note.trim().isEmpty ? null : note.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  // ---------------- Team ----------------
  static Future<List<TeamMember>> teamToday() async {
    final res = await db.rpc('team_today') as List;
    return res.map((e) => TeamMember.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  static Future<List<LeaderRow>> leaderboard(String period) async {
    final res = await db.rpc('leaderboard', params: {'p_period': period}) as List;
    return res.map((e) => LeaderRow.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  static Future<int> teamWeekRate() async {
    final res = await db.rpc('team_stats');
    if (res == null) return 0;
    return ((res as Map)['week_rate'] as num?)?.toInt() ?? 0;
  }

  static Future<void> cheer(String toUser, String emoji) async {
    await db.rpc('send_cheer', params: {'p_to': toUser, 'p_emoji': emoji});
  }

  // ---------------- Profile / Progress ----------------
  static Future<MemberStats> memberStats([String? userId]) async {
    final res = await db.rpc('member_stats', params: {'p_user': userId});
    return MemberStats.fromJson(Map<String, dynamic>.from(res as Map));
  }

  static Future<List<PracticeLog>> logs(String userId, {int days = 400}) async {
    final since = DateTime.now().subtract(Duration(days: days));
    final res = await db
        .from('practice_logs')
        .select('practice_date, completed_at, exercise_ids, watched_seconds, points')
        .eq('user_id', userId)
        .eq('day_complete', true)
        .gte('practice_date', _d(since))
        .order('practice_date', ascending: false);
    return (res as List).map((e) => PracticeLog.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  static Future<Map<DateTime, PracticeNote>> notes(String userId) async {
    final res = await db
        .from('practice_notes')
        .select('practice_date, mood, note')
        .eq('user_id', userId)
        .order('practice_date', ascending: false)
        .limit(400);
    final out = <DateTime, PracticeNote>{};
    for (final e in res as List) {
      final n = PracticeNote.fromJson(Map<String, dynamic>.from(e as Map));
      out[n.date] = n;
    }
    return out;
  }

  static Future<void> updateMyProfile(Map<String, dynamic> fields) async {
    await db.from('profiles').update(fields).eq('id', uid!);
  }

  // ---------------- Avatar ----------------
  static const _avatarBucket = 'avatars';

  /// ອັບຮູບໂປຣໄຟລ໌ໃໝ່ → ບັນທຶກລິ້ງໃສ່ profiles → ລຶບຮູບເກົ່າ. ຄືນລິ້ງໃໝ່.
  static Future<String> uploadAvatar(Uint8List bytes, {required String extension}) async {
    final me = uid!;
    final ext = extension.toLowerCase().replaceAll('.', '');
    final mime = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    final fileExt = mime == 'image/jpeg' ? 'jpg' : ext;
    // ຊື່ໄຟລ໌ໃໝ່ທຸກເທື່ອ ເພື່ອບໍ່ໃຫ້ໂທລະສັບສະແດງຮູບເກົ່າທີ່ cache ໄວ້
    final name = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    final path = '$me/$name';
    final bucket = db.storage.from(_avatarBucket);
    await bucket.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: mime, cacheControl: '31536000', upsert: false),
    );
    final url = bucket.getPublicUrl(path);
    await updateMyProfile({'avatar_url': url});
    await _cleanupAvatars(keep: name);
    return url;
  }

  /// ລຶບຮູບໂປຣໄຟລ໌ (ກັບໄປໃຊ້ຕົວອັກສອນຫຍໍ້)
  static Future<void> removeAvatar() async {
    await updateMyProfile({'avatar_url': null});
    await _cleanupAvatars();
  }

  static Future<void> _cleanupAvatars({String? keep}) async {
    try {
      final me = uid!;
      final bucket = db.storage.from(_avatarBucket);
      final files = await bucket.list(path: me);
      final old = files.where((f) => f.name != keep).map((f) => '$me/${f.name}').toList();
      if (old.isNotEmpty) await bucket.remove(old);
    } catch (_) {
      // ລຶບຮູບເກົ່າບໍ່ສຳເລັດກໍບໍ່ເປັນຫຍັງ
    }
  }

  // ---------------- Admin: Exercises ----------------
  static Future<List<Exercise>> exercises() async {
    final res = await db.from('exercises').select().order('category').order('title');
    return (res as List).map((e) => Exercise.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  static Future<void> saveExercise(Map<String, dynamic> data, {String? id}) async {
    if (id == null) {
      await db.from('exercises').insert({...data, 'created_by': uid});
    } else {
      await db.from('exercises').update(data).eq('id', id);
    }
  }

  static Future<void> deleteExercise(String id) => db.from('exercises').delete().eq('id', id);

  // ---------------- Admin: Schedule ----------------
  static Future<Map<DateTime, List<String>>> schedule(DateTime from, DateTime to) async {
    final res = await db
        .from('daily_schedule')
        .select('practice_date, position, exercise_id')
        .gte('practice_date', _d(from))
        .lte('practice_date', _d(to))
        .order('practice_date')
        .order('position');
    final out = <DateTime, List<String>>{};
    for (final e in res as List) {
      final m = e as Map;
      final p = (m['practice_date'] as String).split('-').map(int.parse).toList();
      final d = DateTime(p[0], p[1], p[2]);
      out.putIfAbsent(d, () => []).add(m['exercise_id'] as String);
    }
    return out;
  }

  static Future<void> setSchedule(DateTime date, List<String> exerciseIds) async {
    await db.rpc('admin_set_schedule', params: {'p_date': _d(date), 'p_exercise_ids': exerciseIds});
  }

  static Future<List<Exercise>> practiceSet(DateTime date) async {
    final res = await db.rpc('get_practice_set', params: {'p_date': _d(date)}) as List;
    return res.map((e) => Exercise.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  // ---------------- Admin: Members ----------------
  static Future<List<Member>> members() async {
    final res = await db.from('profiles').select('id, username, display_name, avatar_url, role, active').order('display_name');
    return (res as List).map((e) => Member.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  static Future<void> _adminUsers(Map<String, dynamic> body) async {
    try {
      final res = await db.functions.invoke('admin-users', body: body);
      final data = res.data;
      if (data is Map && data['error'] != null) throw Exception(data['error']);
    } on FunctionException catch (e) {
      final d = e.details;
      throw Exception(d is Map && d['error'] != null ? d['error'] : 'function_error_${e.status}');
    }
  }

  static Future<void> createMember({
    required String username,
    required String password,
    required String displayName,
    required String role,
  }) =>
      _adminUsers({
        'action': 'create',
        'username': username,
        'password': password,
        'display_name': displayName,
        'role': role,
      });

  static Future<void> resetPassword(String userId, String password) =>
      _adminUsers({'action': 'reset_password', 'user_id': userId, 'password': password});

  static Future<void> deleteMember(String userId) => _adminUsers({'action': 'delete', 'user_id': userId});

  static Future<void> updateMember(String userId, {String? role, bool? active, String? displayName}) async {
    await db.rpc('admin_update_member', params: {
      'p_user': userId,
      'p_role': role,
      'p_active': active,
      'p_display_name': displayName,
    });
  }

  // ---------------- Admin: Reports & Settings ----------------
  static Future<List<ReportRow>> report(DateTime from, DateTime to) async {
    final res = await db.rpc('admin_report', params: {'p_from': _d(from), 'p_to': _d(to)}) as List;
    return res.map((e) => ReportRow.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  static Future<Map<String, dynamic>> settings() async {
    final res = await db.from('app_settings').select().eq('id', 1).single();
    return Map<String, dynamic>.from(res);
  }

  static Future<void> saveSettings(Map<String, dynamic> data) async {
    await db.from('app_settings').update({...data, 'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('id', 1);
  }

  // ---------------- Devices ----------------
  static Future<void> registerDevice(String token, String platform) async {
    await db.rpc('register_device', params: {'p_token': token, 'p_platform': platform});
  }

  static Future<void> unregisterDevice(String token) async {
    await db.rpc('unregister_device', params: {'p_token': token});
  }

  static String _d(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
