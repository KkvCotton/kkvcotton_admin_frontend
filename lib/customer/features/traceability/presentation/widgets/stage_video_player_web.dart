// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

class StageVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final String? posterUrl;
  final bool muted;

  const StageVideoPlayer({
    super.key,
    required this.videoUrl,
    this.posterUrl,
    this.muted = false,
  });

  @override
  State<StageVideoPlayer> createState() => _StageVideoPlayerState();
}

class _StageVideoPlayerState extends State<StageVideoPlayer> {
  static int _nextViewId = 0;

  late final String _viewType;
  late final html.VideoElement _videoElement;

  @override
  void initState() {
    super.initState();
    _viewType = 'kkv-stage-video-${_nextViewId++}';
    _videoElement = html.VideoElement()
      ..src = widget.videoUrl
      ..controls = true
      ..preload = 'metadata'
      ..muted = widget.muted
      ..setAttribute('playsinline', 'true')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'contain'
      ..style.backgroundColor = '#1F1E1B'
      ..style.border = 'none'
      ..style.display = 'block';

    if (widget.posterUrl != null && widget.posterUrl!.trim().isNotEmpty) {
      _videoElement.poster = widget.posterUrl!;
    }

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int _) => _videoElement,
    );
  }

  @override
  void didUpdateWidget(covariant StageVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoUrl != oldWidget.videoUrl) {
      _videoElement.src = widget.videoUrl;
      _videoElement.load();
    }
    if (widget.posterUrl != oldWidget.posterUrl) {
      _videoElement.poster = widget.posterUrl ?? '';
    }
    if (widget.muted != oldWidget.muted) {
      _videoElement.muted = widget.muted;
    }
  }

  @override
  void dispose() {
    _videoElement.pause();
    _videoElement.removeAttribute('src');
    _videoElement.load();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
