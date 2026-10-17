import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/reel_models.dart';
import '../providers/reels_providers.dart';
import '../widgets/reel_common.dart';

/// Contributor uploads a video: pick it, title and tags, then it goes
/// straight to Cloudinary and is submitted for review (pending_review).
/// Limits from the API: mp4/mov, 5–180 s, at most 50 MB, one tag or more.
class UploadReelScreen extends ConsumerStatefulWidget {
  const UploadReelScreen({super.key});

  @override
  ConsumerState<UploadReelScreen> createState() => _UploadReelScreenState();
}

class _UploadReelScreenState extends ConsumerState<UploadReelScreen> {
  static const _minSec = 5, _maxSec = 180, _maxBytes = 50 * 1024 * 1024;

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _crops = <String>{};
  final _topics = <String>{};
  File? _video;
  VideoPlayerController? _preview;
  String? _videoError; // a string key, translated when shown
  bool _checking = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _preview?.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final picked = await ImagePicker().pickVideo(source: source, maxDuration: const Duration(seconds: _maxSec));
    if (picked == null || !mounted) return;
    setState(() {
      _checking = true;
      _videoError = null;
    });
    final file = File(picked.path);
    final ext = picked.path.split('.').last.toLowerCase();
    String? error;
    VideoPlayerController? preview;
    if (ext != 'mp4' && ext != 'mov') {
      error = 'reel_err_format';
    } else if (await file.length() > _maxBytes) {
      error = 'reel_err_size';
    } else {
      preview = VideoPlayerController.file(file);
      try {
        await preview.initialize();
        final secs = preview.value.duration.inMilliseconds / 1000;
        if (secs < _minSec || secs > _maxSec + 0.5) error = 'reel_err_length';
      } catch (_) {
        // Some phones cannot preview every codec; the server checks again.
      }
    }
    if (!mounted) {
      await preview?.dispose();
      return;
    }
    await _preview?.dispose();
    setState(() {
      _checking = false;
      _videoError = error;
      _video = error == null ? file : null;
      _preview = error == null ? preview : null;
    });
    if (error != null) await preview?.dispose();
  }

  void _choose() {
    showZSheet<void>(
      context,
      builder: (ctx) => ZPage(
        padding: EdgeInsets.only(bottom: 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ZMenuTile(
              icon: ZIcons.gallery,
              title: context.tr('reel_from_gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pick(ImageSource.gallery);
              },
            ),
            ZMenuTile(
              icon: ZIcons.video,
              title: context.tr('reel_record'),
              onTap: () {
                Navigator.pop(ctx);
                _pick(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  String? get _problem {
    if (_video == null) return 'reel_err_no_video';
    final t = _title.text.trim();
    if (t.length < 3 || t.length > 120) return 'reel_err_title';
    if (_crops.isEmpty && _topics.isEmpty) return 'reel_err_tags';
    return null;
  }

  Future<void> _submit() async {
    final problem = _problem;
    if (problem != null) {
      showZSnack(context, context.tr(problem), tone: ZTone.bad);
      return;
    }
    _preview?.pause();
    await ref.read(reelUploadProvider.notifier).upload(
          video: _video!,
          title: _title.text.trim(),
          description: _description.text.trim(),
          cropTags: _crops.toList(),
          topicTags: _topics.toList(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final upload = ref.watch(reelUploadProvider);
    final tags = ref.watch(reelTagsProvider);
    if (upload.phase == UploadPhase.done) return const _Submitted();

    return PopScope(
      canPop: !upload.busy,
      child: ZScaffold(
        title: context.tr('reels_upload'),
        body: ZScrollBody(
          children: [
            _VideoPicker(
              preview: _preview,
              picked: _video != null,
              checking: _checking,
              error: _videoError == null ? null : context.tr(_videoError!, {'min': '$_minSec', 'max': '$_maxSec'}),
              onPick: upload.busy ? null : _choose,
            ),
            Gap(6.h),
            Text(context.tr('reel_limits', {'min': '$_minSec', 'max': '$_maxSec'}), style: ZType.caption),
            Gap(18.h),
            ZField(
              label: context.tr('reel_title'),
              controller: _title,
              hint: context.tr('reel_title_hint'),
              maxLength: 120,
              enabled: !upload.busy,
            ),
            Gap(10.h),
            ZField(
              label: context.tr('reel_description'),
              controller: _description,
              hint: context.tr('reel_description_hint'),
              maxLines: 4,
              maxLength: 1000,
              enabled: !upload.busy,
            ),
            Gap(14.h),
            ZAsyncView<ReelTags>(
              value: tags,
              loading: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
              onRetry: () => ref.invalidate(reelTagsProvider),
              data: (t) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(context.tr('reel_tags_hint'), style: ZType.caption),
                  if (t.cropTags.isNotEmpty) ...[
                    Gap(10.h),
                    Text(context.tr('reels_by_crop'), style: ZType.label),
                    Gap(6.h),
                    _TagPicker(values: t.cropTags, selected: _crops, onChanged: () => setState(() {})),
                  ],
                  if (t.topicTags.isNotEmpty) ...[
                    Gap(14.h),
                    Text(context.tr('reels_by_topic'), style: ZType.label),
                    Gap(6.h),
                    _TagPicker(values: t.topicTags, selected: _topics, onChanged: () => setState(() {})),
                  ],
                ],
              ),
            ),
            if (upload.phase == UploadPhase.failed && upload.error != null) ...[
              Gap(16.h),
              ZBanner(
                tone: ZTone.bad,
                message: upload.error == 'too_big' ? context.tr('reel_err_size') : upload.error!,
              ),
            ],
          ],
        ),
        bottomBar: ZBottomBar(
          above: upload.busy
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      switch (upload.phase) {
                        UploadPhase.uploading => context.tr('reel_uploading', {'pct': '${(upload.progress * 100).round()}'}),
                        UploadPhase.submitting => context.tr('reel_submitting'),
                        _ => context.tr('reel_preparing'),
                      },
                      style: ZType.caption,
                    ),
                    Gap(6.h),
                    LinearProgressIndicator(
                      value: upload.phase == UploadPhase.uploading ? upload.progress : null,
                      color: ZaraiColors.nehar,
                      backgroundColor: ZaraiColors.neharSoft,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ],
                )
              : null,
          children: [
            ZButton(
              label: context.tr('reel_submit'),
              icon: ZIcons.upload,
              loading: upload.busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoPicker extends StatelessWidget {
  final VideoPlayerController? preview;
  final bool picked, checking;
  final String? error;
  final VoidCallback? onPick;
  const _VideoPicker({required this.preview, required this.picked, required this.checking, this.error, this.onPick});

  @override
  Widget build(BuildContext context) {
    final p = preview;
    final ready = p != null && p.value.isInitialized;
    return ZPanel(
      onTap: ready ? null : onPick,
      padding: EdgeInsets.zero,
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: ready
            ? Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: Colors.black,
                    child: Center(child: AspectRatio(aspectRatio: p.value.aspectRatio, child: VideoPlayer(p))),
                  ),
                  Center(
                    child: ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: p,
                      builder: (_, v, _) => IconButton.filled(
                        onPressed: () => v.isPlaying ? p.pause() : p.play(),
                        style: IconButton.styleFrom(backgroundColor: const Color(0x66000000)),
                        icon: Icon(v.isPlaying ? ZIcons.pause : ZIcons.play, color: Colors.white, size: 28.sp),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    end: 8.w,
                    bottom: 8.h,
                    child: ZButton.tonal(label: context.tr('reel_change'), height: 36, expand: false, onPressed: onPick),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (checking)
                    const CircularProgressIndicator(strokeWidth: 2)
                  else
                    ZIconDisc(icon: picked ? ZIcons.ok : ZIcons.video, color: ZaraiColors.nehar, size: 56),
                  Gap(10.h),
                  Text(context.tr(picked ? 'reel_picked' : 'reel_pick'), style: ZType.label),
                  if (error != null) ...[
                    Gap(6.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Text(error!, textAlign: TextAlign.center, style: ZType.caption.copyWith(color: ZaraiColors.blight)),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Several tags can be chosen.
class _TagPicker extends StatelessWidget {
  final List<String> values;
  final Set<String> selected;
  final VoidCallback onChanged;
  const _TagPicker({required this.values, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8.w,
      runSpacing: 8.h,
      children: [
        for (final v in values)
          FilterChip(
            label: Text(tagLabel(context, v)),
            selected: selected.contains(v),
            showCheckmark: false,
            onSelected: (on) {
              on ? selected.add(v) : selected.remove(v);
              onChanged();
            },
            labelStyle: ZType.label.copyWith(
              color: selected.contains(v) ? Colors.white : ZaraiColors.ink,
              fontSize: 13.sp,
            ),
            color: WidgetStatePropertyAll(selected.contains(v) ? ZaraiColors.nehar : ZaraiColors.surface),
            side: BorderSide(color: selected.contains(v) ? ZaraiColors.nehar : ZaraiColors.rule),
            shape: const StadiumBorder(),
          ),
      ],
    );
  }
}

class _Submitted extends StatelessWidget {
  const _Submitted();

  @override
  Widget build(BuildContext context) {
    return ZScaffold(
      showBack: false,
      title: '',
      body: ZScrollBody(
        children: [
          Gap(28.h),
          Icon(ZIcons.ok, size: 60.sp, color: ZaraiColors.healthy),
          Gap(12.h),
          Text(context.tr('reel_sent_title'), textAlign: TextAlign.center, style: ZType.h1),
          Gap(6.h),
          Text(context.tr('reel_sent_body'), textAlign: TextAlign.center, style: ZType.body.copyWith(color: ZaraiColors.matti)),
        ],
      ),
      bottomBar: ZBottomBar(children: [ZButton(label: context.tr('done'), onPressed: () => Navigator.pop(context))]),
    );
  }
}
