import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:video_player/video_player.dart';
import '../core/theme.dart';

class ProductVideoPlayer extends StatefulWidget {
  const ProductVideoPlayer({super.key, required this.url, this.poster, this.autoplay = false, this.showControls = true});
  final String url;
  final String? poster;
  final bool autoplay, showControls;
  @override
  State<ProductVideoPlayer> createState() => _ProductVideoPlayerState();
}
class _ProductVideoPlayerState extends State<ProductVideoPlayer> {
  VideoPlayerController? _controller;
  bool _failed = false;
  @override
  void initState() { super.initState(); _initialize(); }
  @override
  void didUpdateWidget(covariant ProductVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _initialize();
  }
  Future<void> _initialize() async {
    final previous = _controller;
    _controller = null;
    await previous?.dispose();
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      if (widget.autoplay) await controller.play();
      if (!mounted) { await controller.dispose(); return; }
      setState(() { _controller = controller; _failed = false; });
    } catch (_) {
      await controller.dispose();
      if (mounted) setState(() => _failed = true);
    }
  }
  @override
  void dispose() { _controller?.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_failed || controller == null || !controller.value.isInitialized) {
      return Stack(fit: StackFit.expand, children: [
        if (widget.poster != null)
          CachedNetworkImage(imageUrl: widget.poster!, fit: BoxFit.cover)
        else
          Container(color: StoreColors.cloud100, child: const Center(child: Icon(LucideIcons.video, color: StoreColors.graphite400, size: 30))),
        if (widget.showControls) const Center(child: Icon(LucideIcons.circlePlay, color: Colors.white, size: 38)),
      ]);
    }
    return Stack(fit: StackFit.expand, children: [
      FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: controller.value.size.width,
          height: controller.value.size.height,
          child: VideoPlayer(controller),
        ),
      ),
      if (widget.showControls)
        Positioned(
          right: 10, bottom: 10,
          child: IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
            onPressed: () {
              if (controller.value.isPlaying) {
                controller.pause();
              } else {
                controller.play();
              }
              setState(() {});
            },
            icon: Icon(controller.value.isPlaying ? LucideIcons.pause : LucideIcons.play),
          ),
        ),
    ]);
  }
}
