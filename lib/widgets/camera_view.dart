import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'camera_stream.dart';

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
  StreamSubscription<Uint8List>? _subscription;
  var _attempt = 0;

  @override
  void initState() {
    super.initState();
    _subscription = _open();
  }

  @override
  void didUpdateWidget(covariant Esp32CameraView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.streamUrl != widget.streamUrl) {
      setState(() {
        _error = null;
        _frameBytes = null;
      });
      _restart();
    }
  }

  @override
  void dispose() {
    _cancel();
    super.dispose();
  }

  void _cancel() {
    _subscription?.cancel();
    _subscription = null;
  }

  void _restart() {
    _cancel();
    _subscription = _open();
  }

  StreamSubscription<Uint8List> _open() {
    final attempt = ++_attempt;
    final url = widget.streamUrl;

    return openMjpegStream(url).listen(
      (frame) {
        if (!mounted || attempt != _attempt) return;
        setState(() {
          _frameBytes = frame;
          _error = null;
        });
      },
      onError: (Object _) {
        if (!mounted || attempt != _attempt) return;
        setState(() {
          _error = _frameBytes == null
              ? 'Не удалось подключиться к $url'
              : 'Поток ESP32-CAM прерван';
        });
      },
      onDone: () {
        if (!mounted || attempt != _attempt) return;
        setState(() {
          _error ??= 'Камера завершила передачу';
        });
      },
    );
  }

  void _retry() {
    setState(() => _error = null);
    _restart();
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
              onPressed: _retry,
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
