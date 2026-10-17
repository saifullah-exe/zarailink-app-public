import 'dart:collection';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Downloads upcoming reels to the phone ahead of time, so swiping to them
/// starts at once instead of buffering.
///
/// Only the 480p MP4 (`playback_url`) is cached: it is a single file and
/// plays everywhere. Files are kept for a few days, up to [maxFiles]; the
/// oldest are removed first.
class ReelCache {
  ReelCache._();
  static final instance = ReelCache._();

  /// How many reels past the next one to download ahead.
  static const ahead = 10;

  /// Downloads at the same time; more would slow down the reel being watched.
  static const _parallel = 2;
  static const maxFiles = 40;

  final _manager = CacheManager(Config(
    'zarailinkReels',
    stalePeriod: const Duration(days: 3),
    maxNrOfCacheObjects: maxFiles,
  ));

  final _queue = Queue<String>();
  final _running = <String>{};
  final _done = <String>{};

  bool get _enabled => !kIsWeb;

  /// The downloaded file for [url], or null if it is not fully on the phone.
  Future<File?> file(String url) async {
    if (!_enabled) return null;
    try {
      final info = await _manager.getFileFromCache(url);
      return info?.file;
    } catch (_) {
      return null;
    }
  }

  /// Makes [urls] (nearest first) the download list. Anything queued that is
  /// no longer near the viewer is dropped; downloads already running finish.
  void prefetch(List<String> urls) {
    if (!_enabled) return;
    final wanted = urls.where((u) => u.isNotEmpty && !_done.contains(u) && !_running.contains(u)).toList();
    _queue
      ..clear()
      ..addAll(wanted);
    _pump();
  }

  void _pump() {
    while (_running.length < _parallel && _queue.isNotEmpty) {
      final url = _queue.removeFirst();
      _running.add(url);
      _download(url);
    }
  }

  Future<void> _download(String url) async {
    try {
      // Already on the phone from an earlier session: nothing to fetch.
      if (await _manager.getFileFromCache(url) == null) await _manager.downloadFile(url);
      _done.add(url);
    } catch (_) {
      // Network hiccup: it will stream instead, and may be queued again later.
    } finally {
      _running.remove(url);
      _pump();
    }
  }
}
