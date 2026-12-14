import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../common.dart';

/// Трейлерийг апп дотор тоглуулна (YouTube руу гаралгүй).
class TrailerPage extends StatefulWidget {
  const TrailerPage({super.key, required this.videoKey, required this.title});

  final String videoKey;
  final String title;

  @override
  State<TrailerPage> createState() => _TrailerPageState();
}

class _TrailerPageState extends State<TrailerPage> {
  // Chrome дуутай видеог автоматаар эхлүүлэхийг хориглодог тул web дээр
  // YouTube дуугүй тоглодог. Хэрэглэгч тоглуулагч дээр өөрөө дарвал дуутай
  // тоглоно. Утсан дээр автоматаар, дуутай эхэлнэ.
  late final _controller = YoutubePlayerController.fromVideoId(
    videoId: widget.videoKey,
    autoPlay: !kIsWeb,
    params: const YoutubePlayerParams(
      mute: false,
      showControls: true,
      showFullscreenButton: true,
      strictRelatedVideos: true,
    ),
  );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  Future<void> _openInYoutube() async {
    final ok = await launchUrl(
      Uri.parse('https://www.youtube.com/watch?v=${widget.videoKey}'),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && mounted) notify(context, 'YouTube нээж чадсангүй.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${widget.title} · Трейлер'),
        actions: [
          IconButton(
            tooltip: 'YouTube-д нээх',
            onPressed: _openInYoutube,
            icon: const Icon(Icons.open_in_new),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                YoutubePlayer(controller: _controller, aspectRatio: 16 / 9),
                if (kIsWeb)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      '▶ Видео дээр дарж дуутай тоглуулна уу',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
