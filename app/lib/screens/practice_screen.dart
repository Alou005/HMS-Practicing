import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../models.dart';
import '../services/api.dart';
import '../theme.dart';
import '../utils/lao.dart';

/// ໜ້າຈໍຊ້ອມ: ຫຼິ້ນຄລິບ YouTube ແລະ ນັບເວລາທີ່ເບິ່ງແທ້
/// (ລາກຂ້າມ ຫຼື ເລັ່ງຄວາມໄວ ຈະບໍ່ຖືກນັບ)
class PracticeScreen extends StatefulWidget {
  final HomeData home;
  const PracticeScreen({super.key, required this.home});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  // ເກັບຄວາມຄືບໜ້າໄວ້ ຖ້າອອກຈາກໜ້ານີ້ແລ້ວກັບມາໃໝ່ໃນມື້ດຽວກັນ
  static final Map<String, double> _savedProgress = {};
  static String? _savedDay;

  late final YoutubePlayerController _controller;
  StreamSubscription<YoutubePlayerValue>? _stateSub;
  Timer? _ticker;
  final _wall = Stopwatch();

  int _index = 0;
  final Map<String, double> _watched = {};
  final Map<String, int> _actualDuration = {};
  double _lastPos = -1;
  bool _playing = false;
  bool _submitting = false;
  bool _advancing = false;

  List<Exercise> get _set => widget.home.set;
  Exercise get _current => _set[_index];
  String get _dayKey => isoDate(widget.home.today);

  @override
  void initState() {
    super.initState();
    if (_savedDay != _dayKey) {
      _savedProgress.clear();
      _savedDay = _dayKey;
    }
    for (final e in _set) {
      _watched[e.id] = _savedProgress[e.id] ?? 0.0;
    }
    // ເລີ່ມຈາກຄລິບທຳອິດທີ່ຍັງບໍ່ຄົບ
    _index = max(0, _set.indexWhere((e) => !_isDone(e)));

    _controller = YoutubePlayerController.fromVideoId(
      videoId: _current.youtubeId,
      autoPlay: true,
      params: const YoutubePlayerParams(
        showControls: true,
        showFullscreenButton: true,
        strictRelatedVideos: true,
        enableCaption: false,
        playsInline: true,
        // ຈຳເປັນ: ບໍ່ດັ່ງນັ້ນ YouTube ຈະຂຶ້ນ Error 152/153 "Video unavailable"
        origin: 'https://www.youtube-nocookie.com',
      ),
    );
    _stateSub = _controller.listen(_onPlayerValue);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _stateSub?.cancel();
    _controller.close();
    WakelockPlus.disable();
    super.dispose();
  }

  // ---------------- ການນັບເວລາ ----------------
  void _onPlayerValue(YoutubePlayerValue v) {
    final wasPlaying = _playing;
    _playing = v.playerState == PlayerState.playing;
    if (_playing && !wasPlaying) {
      _wall
        ..reset()
        ..start();
    }
    final d = v.metaData.duration.inSeconds;
    if (d > 0 && v.metaData.videoId == _current.youtubeId && _actualDuration[_current.id] != d) {
      _actualDuration[_current.id] = d;
    }
    if (v.playerState == PlayerState.ended) _onEnded();
    if (mounted) setState(() {});
  }

  Future<void> _tick() async {
    if (!_playing) {
      _lastPos = -1;
      return;
    }
    double pos;
    try {
      pos = await _controller.currentTime;
    } catch (_) {
      return;
    }
    final wallSec = _wall.elapsedMilliseconds / 1000.0;
    _wall
      ..reset()
      ..start();
    if (_lastPos >= 0) {
      final delta = pos - _lastPos;
      // ນັບສະເພາະການຫຼິ້ນປົກກະຕິ: ບໍ່ນັບການລາກຂ້າມ ແລະ ບໍ່ນັບເກີນເວລາຈິງ (ກັນການເລັ່ງຄວາມໄວ)
      if (delta > 0 && delta < 3) {
        final credit = min(delta, wallSec * 1.25);
        final id = _current.id;
        _watched[id] = min((_watched[id] ?? 0.0) + credit, _current.durationSec.toDouble());
        _savedProgress[id] = _watched[id]!;
        if (mounted) setState(() {});
      }
    }
    _lastPos = pos;
  }

  void _onEnded() {
    final e = _current;
    if (_meetsActual(e)) {
      // ເບິ່ງຈົບແລ້ວ: ຖ້າຄວາມຍາວຈິງສັ້ນກວ່າທີ່ Admin ຕັ້ງໄວ້ ໃຫ້ນັບວ່າຄົບ
      _watched[e.id] = max(_watched[e.id] ?? 0.0, e.durationSec.toDouble());
      _savedProgress[e.id] = _watched[e.id]!;
    }
    if (_advancing) return;
    final next = _set.indexWhere((x) => !_isDone(x));
    if (next >= 0 && next != _index) {
      _advancing = true;
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        _advancing = false;
        _select(next);
      });
    }
  }

  int _requiredFor(Exercise e) {
    final actual = _actualDuration[e.id] ?? 0;
    final base = actual > 0 ? min(actual, e.durationSec) : e.durationSec;
    return (base * widget.home.threshold).floor();
  }

  bool _meetsActual(Exercise e) => (_watched[e.id] ?? 0.0) >= _requiredFor(e);

  bool _isDone(Exercise e) => (_watched[e.id] ?? 0.0) >= (e.durationSec * widget.home.threshold).floor() || _meetsActual(e);

  bool get _allDone => _set.every(_isDone);

  void _select(int i) {
    if (i == _index) return;
    setState(() {
      _index = i;
      _lastPos = -1;
      _playing = false;
    });
    _controller.loadVideoById(videoId: _set[i].youtubeId);
  }

  Future<void> _complete() async {
    setState(() => _submitting = true);
    try {
      final payload = <String, int>{};
      for (final e in _set) {
        final w = _watched[e.id] ?? 0.0;
        payload[e.id] = _meetsActual(e) ? max(w, e.durationSec.toDouble()).ceil() : w.ceil();
      }
      final result = await Api.completePractice(payload);
      _savedProgress.clear();
      if (mounted) Navigator.of(context).pop(result);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = _current;
    final watched = (_watched[e.id] ?? 0.0).floor();
    final required = _requiredFor(e);
    final alreadyDone = widget.home.done;

    return YoutubePlayerScaffold(
      controller: _controller,
      aspectRatio: 16 / 9,
      builder: (context, player) => Scaffold(
        appBar: AppBar(title: Text('Daily Practice · ${laoShortDate(widget.home.today)}')),
        body: Column(
          children: [
            player,
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  Text('${e.emoji} ${e.title}', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  if ((e.description ?? '').isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(e.description!, style: t.bodyMedium?.copyWith(color: HmsColors.muted)),
                  ],
                  const SizedBox(height: 12),
                  _ProgressRow(
                    label: 'ເບິ່ງແລ້ວ ${formatDuration(min(watched, e.durationSec))} / ຕ້ອງການ ${formatDuration(required)}',
                    value: required == 0 ? 1.0 : min(1.0, watched / required),
                    done: _isDone(e),
                  ),
                  const SizedBox(height: 20),
                  Text('ຊຸດຝຶກມື້ນີ້ (${_set.where(_isDone).length}/${_set.length})',
                      style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Card(
                    child: Column(
                      children: [
                        for (var i = 0; i < _set.length; i++)
                          ListTile(
                            selected: i == _index,
                            onTap: () => _select(i),
                            leading: CircleAvatar(
                              backgroundColor: _isDone(_set[i]) ? HmsColors.success : HmsColors.bg,
                              child: _isDone(_set[i])
                                  ? const Icon(Icons.check, color: Colors.white)
                                  : Text(_set[i].emoji, style: const TextStyle(fontSize: 18)),
                            ),
                            title: Text(_set[i].title),
                            subtitle: Text(_set[i].categoryLabel),
                            trailing: i == _index && _playing
                                ? const Icon(Icons.graphic_eq, color: HmsColors.primary)
                                : Text(formatDuration(_set[i].durationSec)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '💡 ກົດຫຼິ້ນແລ້ວເຮັດຕາມຄລິບ. ລະບົບນັບສະເພາະເວລາທີ່ຫຼິ້ນແທ້ — ການລາກຂ້າມຈະບໍ່ຖືກນັບ.',
                    style: t.bodySmall?.copyWith(color: HmsColors.muted),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: alreadyDone
                      ? OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('ມື້ນີ້ບັນທຶກແລ້ວ ✅ ກັບໜ້າຫຼັກ'),
                        )
                      : FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: HmsColors.success),
                          onPressed: _allDone && !_submitting ? _complete : null,
                          icon: _submitting
                              ? const SizedBox(
                                  width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3))
                              : Icon(_allDone ? Icons.check_circle : Icons.lock_outline),
                          label: Text(_allDone ? 'ໝາຍວ່າສຳເລັດການຊ້ອມມື້ນີ້' : 'ເຮັດຕາມຄລິບໃຫ້ຄົບກ່ອນ'),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  final String label;
  final double value;
  final bool done;
  const _ProgressRow({required this.label, required this.value, required this.done});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          minHeight: 12,
          value: value.clamp(0, 1).toDouble(),
          backgroundColor: Colors.white,
          color: done ? HmsColors.success : HmsColors.primary,
        ),
      ),
      const SizedBox(height: 6),
      Text(done ? '✅ ຄລິບນີ້ຄົບແລ້ວ' : label),
    ]);
  }
}
