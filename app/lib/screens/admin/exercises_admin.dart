import 'dart:async';

import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../models.dart';
import '../../services/api.dart';
import '../../theme.dart';
import '../../utils/lao.dart';

/// ຈັດການຄລິບຝຶກ (YouTube)
class ExercisesAdmin extends StatefulWidget {
  const ExercisesAdmin({super.key});

  @override
  State<ExercisesAdmin> createState() => _ExercisesAdminState();
}

class _ExercisesAdminState extends State<ExercisesAdmin> {
  List<Exercise> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.exercises();
      if (mounted) setState(() => _items = r);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([Exercise? e]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ExerciseEditPage(exercise: e)),
    );
    if (saved == true) _load();
  }

  Future<void> _toggle(Exercise e, bool v) async {
    try {
      await Api.saveExercise({'active': v}, id: e.id);
      _load();
    } catch (err) {
      if (mounted) showSnack(context, friendlyError(err), error: true);
    }
  }

  Future<void> _delete(Exercise e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ລຶບຄລິບນີ້?'),
        content: Text('“${e.title}” ຈະຖືກລຶບອອກຈາກຕາຕະລາງທັງໝົດ.\n(ຖ້າພຽງບໍ່ຢາກໃຊ້ຊົ່ວຄາວ ໃຫ້ປິດສະວິດແທນ)'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ຍົກເລີກ')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: HmsColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ລຶບ'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.deleteExercise(e.id);
      _load();
    } catch (err) {
      if (mounted) showSnack(context, friendlyError(err), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('ເພີ່ມຄລິບ'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? ListView(children: const [
                      Padding(
                        padding: EdgeInsets.all(32),
                        child: Text('ຍັງບໍ່ມີຄລິບ — ກົດ "ເພີ່ມຄລິບ" ເພື່ອໃສ່ລິ້ງ YouTube ທຳອິດ',
                            textAlign: TextAlign.center),
                      ),
                    ])
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                      children: [
                        for (final e in _items)
                          Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              onTap: () => _edit(e),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Opacity(
                                  opacity: e.active ? 1 : 0.4,
                                  child: Image.network(
                                    'https://img.youtube.com/vi/${e.youtubeId}/default.jpg',
                                    width: 64,
                                    height: 48,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        SizedBox(width: 64, height: 48, child: Center(child: Text(e.emoji))),
                                  ),
                                ),
                              ),
                              title: Text(e.title, style: TextStyle(color: e.active ? null : HmsColors.muted)),
                              subtitle: Text('${e.emoji} ${e.categoryLabel} · ${formatDuration(e.durationSec)}'),
                              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                Switch(value: e.active, onChanged: (v) => _toggle(e, v)),
                                IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(e)),
                              ]),
                            ),
                          ),
                      ],
                    ),
            ),
    );
  }
}

/// ໜ້າເພີ່ມ / ແກ້ໄຂຄລິບ ພ້ອມເບິ່ງຕົວຢ່າງ ແລະ ກວດຄວາມຍາວອັດຕະໂນມັດ
class ExerciseEditPage extends StatefulWidget {
  final Exercise? exercise;
  const ExerciseEditPage({super.key, this.exercise});

  @override
  State<ExerciseEditPage> createState() => _ExerciseEditPageState();
}

class _ExerciseEditPageState extends State<ExerciseEditPage> {
  late final _link = TextEditingController(
      text: widget.exercise == null ? '' : 'https://youtu.be/${widget.exercise!.youtubeId}');
  late final _title = TextEditingController(text: widget.exercise?.title ?? '');
  late final _desc = TextEditingController(text: widget.exercise?.description ?? '');
  late final _min = TextEditingController(
      text: widget.exercise == null ? '' : '${widget.exercise!.durationSec ~/ 60}');
  late final _sec = TextEditingController(
      text: widget.exercise == null ? '' : '${widget.exercise!.durationSec % 60}');
  late String _category = widget.exercise?.category ?? 'warmup';

  YoutubePlayerController? _preview;
  StreamSubscription<YoutubePlayerValue>? _sub;
  String? _previewId;
  int _detected = 0;
  bool _saving = false;
  bool _errorShown = false;

  @override
  void initState() {
    super.initState();
    if (widget.exercise != null) _loadPreview();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _preview?.close();
    super.dispose();
  }

  void _loadPreview() {
    final id = extractYoutubeId(_link.text);
    if (id == null) {
      showSnack(context, 'ລິ້ງ YouTube ບໍ່ຖືກຕ້ອງ', error: true);
      return;
    }
    if (id == _previewId) return;
    _previewId = id;
    _detected = 0;
    _errorShown = false;
    final isNew = _preview == null;
    if (isNew) {
      _preview = YoutubePlayerController.fromVideoId(
        videoId: id,
        autoPlay: false,
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: false,
          playsInline: true,
          origin: 'https://www.youtube-nocookie.com',
        ),
      );
      _sub = _preview!.listen((v) {
        final d = v.metaData.duration.inSeconds;
        if (d > 0 && d != _detected) {
          setState(() => _detected = d);
          if (_min.text.isEmpty && _sec.text.isEmpty) _applyDetected();
        }
        if (v.error != YoutubeError.none && !_errorShown && mounted) {
          _errorShown = true;
          showSnack(context, 'ຫຼິ້ນຄລິບນີ້ໃນແອັບບໍ່ໄດ້ (ເຈົ້າຂອງອາດປິດການ Embed) — ກະລຸນາເລືອກຄລິບອື່ນ',
              error: true);
        }
      });
    }
    if (!isNew) _preview!.cueVideoById(videoId: id);
    setState(() {});
  }

  void _applyDetected() {
    _min.text = '${_detected ~/ 60}';
    _sec.text = '${_detected % 60}';
    setState(() {});
  }

  Future<void> _save() async {
    final id = extractYoutubeId(_link.text);
    final duration = (int.tryParse(_min.text.trim()) ?? 0) * 60 + (int.tryParse(_sec.text.trim()) ?? 0);
    String? problem;
    if (id == null) {
      problem = 'ລິ້ງ YouTube ບໍ່ຖືກຕ້ອງ';
    } else if (_title.text.trim().isEmpty) {
      problem = 'ກະລຸນາໃສ່ຊື່ຄລິບ';
    } else if (duration < 10) {
      problem = 'ກະລຸນາໃສ່ຄວາມຍາວຄລິບ (ກົດຫຼິ້ນຕົວຢ່າງເພື່ອກວດອັດຕະໂນມັດ)';
    }
    if (problem != null) {
      showSnack(context, problem, error: true);
      return;
    }

    setState(() => _saving = true);
    try {
      await Api.saveExercise({
        'title': _title.text.trim(),
        'youtube_id': id,
        'category': _category,
        'duration_sec': duration,
        'description': _desc.text.trim().isEmpty ? null : _desc.text.trim(),
      }, id: widget.exercise?.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.exercise == null ? 'ເພີ່ມຄລິບໃໝ່' : 'ແກ້ໄຂຄລິບ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _link,
            decoration: InputDecoration(
              labelText: 'ລິ້ງ YouTube',
              hintText: 'https://youtu.be/...',
              suffixIcon: IconButton(icon: const Icon(Icons.play_circle_outline), onPressed: _loadPreview),
            ),
            onSubmitted: (_) => _loadPreview(),
          ),
          const SizedBox(height: 12),
          if (_preview != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: YoutubePlayer(controller: _preview!, aspectRatio: 16 / 9),
            ),
            const SizedBox(height: 6),
            Text(
              _detected > 0
                  ? 'ຄວາມຍາວຄລິບຈິງ: ${formatDuration(_detected)}'
                  : 'ກົດຫຼິ້ນຕົວຢ່າງ ເພື່ອໃຫ້ລະບົບກວດຄວາມຍາວອັດຕະໂນມັດ',
              style: const TextStyle(color: HmsColors.muted),
            ),
            if (_detected > 0)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: _applyDetected, child: const Text('ໃຊ້ຄວາມຍາວນີ້')),
              ),
            const SizedBox(height: 12),
          ],
          TextField(controller: _title, decoration: const InputDecoration(labelText: 'ຊື່ຄລິບ')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _category,
            decoration: const InputDecoration(labelText: 'ໝວດໝູ່'),
            items: [
              for (final c in categoryLabels.entries)
                DropdownMenuItem(value: c.key, child: Text('${categoryEmoji[c.key]} ${c.value}')),
            ],
            onChanged: (v) => setState(() => _category = v ?? _category),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _min,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ນາທີ'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _sec,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ວິນາທີ'),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _desc,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'ຄຳແນະນຳ (ບໍ່ບັງຄັບ)', hintText: 'ເຊັ່ນ: ຢືນຊື່ ຫາຍໃຈເຂົ້າທາງດັງ'),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _saving ? null : _save, child: const Text('ບັນທຶກ')),
        ],
      ),
    );
  }
}
