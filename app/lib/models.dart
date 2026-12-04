import 'utils/lao.dart';

int _i(dynamic v) => v == null ? 0 : (v is num ? v.toInt() : int.tryParse(v.toString()) ?? 0);

class Exercise {
  final String id;
  final String title;
  final String youtubeId;
  final String category;
  final int durationSec;
  final String? description;
  final bool active;

  Exercise({
    required this.id,
    required this.title,
    required this.youtubeId,
    required this.category,
    required this.durationSec,
    this.description,
    this.active = true,
  });

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
        id: j['id'] as String,
        title: j['title'] as String,
        youtubeId: j['youtube_id'] as String,
        category: j['category'] as String,
        durationSec: _i(j['duration_sec']),
        description: j['description'] as String?,
        active: j['active'] as bool? ?? true,
      );

  String get categoryLabel => categoryLabels[category] ?? category;
  String get emoji => categoryEmoji[category] ?? '🎵';
}

class StreakInfo {
  final int current, best, freezesLeft, totalPoints, totalPractices;
  StreakInfo(this.current, this.best, this.freezesLeft, this.totalPoints, this.totalPractices);
  factory StreakInfo.fromJson(Map<String, dynamic>? j) => StreakInfo(
        _i(j?['current']), _i(j?['best']), _i(j?['freezes_left']),
        _i(j?['total_points']), _i(j?['total_practices']),
      );
}

class HomeData {
  final DateTime today;
  final String userId;
  final String displayName;
  final String role;
  final bool done;
  final int sessionsDone, sessionsRequired;
  final StreakInfo streak;
  final List<Exercise> set;
  final bool isAutoSet;
  final double threshold;
  final String teamName;
  final int teamDone, teamTotal;
  final bool notifyEnabled;
  final String reminderTime, dangerTime;

  HomeData.fromJson(Map<String, dynamic> j)
      : today = parseDate(j['today'] as String),
        userId = j['profile']['id'] as String,
        displayName = j['profile']['display_name'] as String,
        role = j['profile']['role'] as String,
        done = j['done'] as bool? ?? false,
        sessionsDone = _i(j['sessions_done']),
        sessionsRequired = _i(j['sessions_required']) < 1 ? 1 : _i(j['sessions_required']),
        streak = StreakInfo.fromJson(j['streak'] as Map<String, dynamic>?),
        set = ((j['set'] as List?) ?? [])
            .map((e) => Exercise.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        isAutoSet = ((j['set'] as List?) ?? []).any((e) => (e as Map)['is_auto'] == true),
        threshold = (j['threshold'] as num?)?.toDouble() ?? 0.9,
        teamName = j['team_name'] as String? ?? 'HMS',
        teamDone = _i(j['team']?['done']),
        teamTotal = _i(j['team']?['total']),
        notifyEnabled = j['profile']['notify_enabled'] as bool? ?? true,
        reminderTime = j['profile']['reminder_time'] as String? ?? '08:00:00',
        dangerTime = j['profile']['danger_time'] as String? ?? '21:00:00';

  bool get isAdmin => role == 'admin';
  int get totalSeconds => set.fold(0, (a, e) => a + e.durationSec);
}

class BadgeInfo {
  final String code, name, emoji, description;
  final DateTime? earnedAt;
  BadgeInfo(this.code, this.name, this.emoji, this.description, this.earnedAt);
  factory BadgeInfo.fromJson(Map<String, dynamic> j) => BadgeInfo(
        j['code'] as String,
        j['name'] as String,
        j['emoji'] as String,
        j['description'] as String? ?? '',
        j['earned_at'] == null ? null : DateTime.parse(j['earned_at'] as String),
      );
  bool get earned => earnedAt != null;
}

class CompleteResult {
  final bool already;
  final bool dayComplete;
  final int sessionsDone, sessionsRequired;
  final int streak, best, points, totalPoints;
  final List<BadgeInfo> newBadges;
  CompleteResult.fromJson(Map<String, dynamic> j)
      : already = j['already'] as bool? ?? false,
        dayComplete = j['day_complete'] as bool? ?? true,
        sessionsDone = _i(j['sessions_done']),
        sessionsRequired = _i(j['sessions_required']) < 1 ? 1 : _i(j['sessions_required']),
        streak = _i(j['streak']),
        best = _i(j['best']),
        points = _i(j['points']),
        totalPoints = _i(j['total_points']),
        newBadges = ((j['new_badges'] as List?) ?? [])
            .map((e) => BadgeInfo.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
}

class TeamMember {
  final String userId, displayName, role;
  final String? avatarUrl;
  final bool done;
  final DateTime? completedAt;
  final int streak, cheers;
  final bool iCheered;
  TeamMember.fromJson(Map<String, dynamic> j)
      : userId = j['user_id'] as String,
        displayName = j['display_name'] as String,
        avatarUrl = j['avatar_url'] as String?,
        role = j['role'] as String? ?? 'member',
        done = j['done'] as bool? ?? false,
        completedAt = j['completed_at'] == null ? null : DateTime.parse(j['completed_at'] as String).toLocal(),
        streak = _i(j['current_streak']),
        cheers = _i(j['cheers_count']),
        iCheered = j['i_cheered'] as bool? ?? false;
}

class LeaderRow {
  final String userId, displayName;
  final String? avatarUrl;
  final int points, days, streak;
  LeaderRow.fromJson(Map<String, dynamic> j)
      : userId = j['user_id'] as String,
        displayName = j['display_name'] as String,
        avatarUrl = j['avatar_url'] as String?,
        points = _i(j['points']),
        days = _i(j['days']),
        streak = _i(j['current_streak']);
}

class PracticeLog {
  final DateTime date;
  final DateTime completedAt;
  final int exerciseCount, watchedSeconds, points;
  PracticeLog.fromJson(Map<String, dynamic> j)
      : date = parseDate(j['practice_date'] as String),
        completedAt = DateTime.parse(j['completed_at'] as String).toLocal(),
        exerciseCount = ((j['exercise_ids'] as List?) ?? []).length,
        watchedSeconds = _i(j['watched_seconds']),
        points = _i(j['points']);
}

class PracticeNote {
  final DateTime date;
  final int? mood;
  final String? note;
  PracticeNote.fromJson(Map<String, dynamic> j)
      : date = parseDate(j['practice_date'] as String),
        mood = j['mood'] == null ? null : _i(j['mood']),
        note = j['note'] as String?;
}

class MemberStats {
  final String userId, displayName, username, role;
  final String? avatarUrl;
  final DateTime createdAt;
  final StreakInfo streak;
  final List<BadgeInfo> badges;
  final Set<DateTime> freezeDays;
  final DateTime today;
  MemberStats.fromJson(Map<String, dynamic> j)
      : userId = j['profile']['id'] as String,
        displayName = j['profile']['display_name'] as String,
        username = j['profile']['username'] as String,
        avatarUrl = j['profile']['avatar_url'] as String?,
        role = j['profile']['role'] as String,
        createdAt = DateTime.parse(j['profile']['created_at'] as String).toLocal(),
        streak = StreakInfo.fromJson(j['streak'] as Map<String, dynamic>?),
        badges = ((j['badges'] as List?) ?? [])
            .map((e) => BadgeInfo.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        freezeDays = ((j['freezes'] as List?) ?? []).map((e) => parseDate(e as String)).toSet(),
        today = parseDate(j['today'] as String);
}

class Member {
  final String id, username, displayName, role;
  final String? avatarUrl;
  final bool active;
  Member.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        username = j['username'] as String,
        displayName = j['display_name'] as String,
        avatarUrl = j['avatar_url'] as String?,
        role = j['role'] as String,
        active = j['active'] as bool? ?? true;
}

class ReportRow {
  final String displayName, username;
  final int daysPracticed, possibleDays, rate, points, currentStreak, bestStreak, freezesUsed;
  final String? lastPractice;
  ReportRow.fromJson(Map<String, dynamic> j)
      : displayName = j['display_name'] as String,
        username = j['username'] as String,
        daysPracticed = _i(j['days_practiced']),
        possibleDays = _i(j['possible_days']),
        rate = _i(j['rate']),
        points = _i(j['points']),
        currentStreak = _i(j['current_streak']),
        bestStreak = _i(j['best_streak']),
        freezesUsed = _i(j['freezes_used']),
        lastPractice = j['last_practice'] as String?;
}

class AppSettings {
  Map<String, dynamic> raw;
  AppSettings(this.raw);
}
