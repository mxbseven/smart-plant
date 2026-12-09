import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'camera_stream.dart';

/// Область просмотра: MJPEG-поток веб-камеры или ESP32-CAM.
///
/// Каждый принятый кадр отдаётся в [onFrame]: по нему монитор
/// запускает распознавание болезни поверх видео.
class CameraViewport extends StatelessWidget {
  const CameraViewport({
    super.key,
    required this.streamUrl,
    this.onFrame,
  });

  final String streamUrl;
  final ValueChanged<Uint8List>? onFrame;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Palette.camera,
        borderRadius: BorderRadius.circular(Corners.card),
      ),
      child: MjpegCameraView(streamUrl: streamUrl, onFrame: onFrame),
    );
  }
}

/// Читает MJPEG-поток и показывает последний кадр.
class MjpegCameraView extends StatefulWidget {
  const MjpegCameraView({
    super.key,
    required this.streamUrl,
    this.onFrame,
  });

  final String streamUrl;
  final ValueChanged<Uint8List>? onFrame;

  @override
  State<MjpegCameraView> createState() => _MjpegCameraViewState();
}

class _MjpegCameraViewState extends State<MjpegCameraView> {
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
  void didUpdateWidget(covariant MjpegCameraView oldWidget) {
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
        widget.onFrame?.call(frame);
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
              : 'Поток камеры прерван';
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
      return Center(
        child: CircularProgressIndicator(color: Palette.accent),
      );
    }

    return Image.memory(_frameBytes!, gaplessPlayback: true, fit: BoxFit.cover);
  }
}
