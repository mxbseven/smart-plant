import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Область просмотра: реальный поток ESP32-CAM или демо-кадр.
class CameraViewport extends StatelessWidget {
  const CameraViewport({
    super.key,
    required this.demoMode,
    required this.streamUrl,
    required this.angle,
  });

  final bool demoMode;
  final String streamUrl;
  final int angle;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Palette.camera,
        borderRadius: BorderRadius.circular(Corners.card),
      ),
      child: demoMode
          ? DemoCameraView(angle: angle)
          : Esp32CameraView(streamUrl: streamUrl),
    );
  }
}

class DemoCameraView extends StatelessWidget {
  const DemoCameraView({super.key, required this.angle});

  final int angle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.videocam_outlined, color: Colors.white54, size: 30),
          const SizedBox(height: Gap.sm),
          Text(
            'Азимут $angle°',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Gap.xs),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: Gap.xl),
            child: Text(
              'Демо-режим. Реальная камера подключается во вкладке «Настройки»',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white54,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Читает MJPEG-поток ESP32-CAM и показывает последний кадр.
class Esp32CameraView extends StatefulWidget {
  const Esp32CameraView({super.key, required this.streamUrl});

  final String streamUrl;

  @override
  State<Esp32CameraView> createState() => _Esp32CameraViewState();
}

class _Esp32CameraViewState extends State<Esp32CameraView> {
  Uint8List? _frameBytes;
  String? _error;
  HttpClient? _client;
  StreamSubscription<List<int>>? _subscription;

  @override
  void initState() {
    super.initState();
    _connectStream();
  }

  @override
  void didUpdateWidget(covariant Esp32CameraView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.streamUrl != widget.streamUrl) {
      _disconnect();
      _connectStream();
    }
  }

  @override
  void dispose() {
    _disconnect();
    super.dispose();
  }

  void _disconnect() {
    _subscription?.cancel();
    _client?.close(force: true);
  }

  Future<void> _connectStream() async {
    setState(() => _error = null);
    try {
      _client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
      final request = await _client!.getUrl(Uri.parse(widget.streamUrl));
      final response = await request.close();

      final buffer = <int>[];
      _subscription = response.listen(
        (chunk) {
          buffer.addAll(chunk);
          if (buffer.length > 600000) {
            buffer.clear();
            return;
          }

          var soi = -1;
          for (var i = 0; i < buffer.length - 1; i++) {
            if (buffer[i] == 0xFF && buffer[i + 1] == 0xD8) {
              soi = i;
              break;
            }
          }
          if (soi == -1) return;

          var eoi = -1;
          for (var i = soi + 2; i < buffer.length - 1; i++) {
            if (buffer[i] == 0xFF && buffer[i + 1] == 0xD9) {
              eoi = i;
              break;
            }
          }

          if (eoi != -1) {
            final jpeg = Uint8List.fromList(buffer.sublist(soi, eoi + 2));
            buffer.removeRange(0, eoi + 2);
            if (mounted) setState(() => _frameBytes = jpeg);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _error = 'Поток ESP32-CAM прерван');
        },
        onDone: () {
          if (mounted) setState(() => _error = 'Камера завершила передачу');
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Не удалось подключиться к ${widget.streamUrl}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.videocam_off, color: Colors.white54, size: 30),
            const SizedBox(height: Gap.sm),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
            TextButton(
              onPressed: _connectStream,
              child: const Text('Переподключить'),
            ),
          ],
        ),
      );
    }

    if (_frameBytes == null) {
      return const Center(
        child: CircularProgressIndicator(color: Palette.accent),
      );
    }

    return Image.memory(_frameBytes!, gaplessPlayback: true, fit: BoxFit.cover);
  }
}
