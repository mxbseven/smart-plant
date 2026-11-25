import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

/// Открывает MJPEG-поток ESP32-CAM и отдаёт кадры JPEG по мере поступления.
///
/// Соединение закрывается, когда подписчик отменяет поток.
Stream<Uint8List> openMjpegStream(String url) {
  final controller = StreamController<Uint8List>();
  HttpClient? client;
  StreamSubscription<List<int>>? source;
  var attempt = 0;
  var opened = false;

  void teardown() {
    source?.cancel();
    source = null;
    client?.close(force: true);
    client = null;
  }

  controller.onListen = () {
    if (opened) return;
    opened = true;
    attempt++;

    () async {
      try {
        final http = HttpClient()
          ..connectionTimeout = const Duration(seconds: 4);
        client = http;
        final request = await http.getUrl(Uri.parse(url));
        final response = await request.close();
        final current = attempt;

        final buffer = <int>[];
        source = response.listen(
          (chunk) {
            if (current != attempt || controller.isClosed) return;
            buffer.addAll(chunk);
            if (buffer.length > 600000) {
              buffer.clear();
              return;
            }

            final start = _indexOfStart(buffer);
            if (start < 0) return;
            final end = _indexOfEnd(buffer, start);
            if (end < 0) return;

            final frame = Uint8List.fromList(buffer.sublist(start, end + 2));
            buffer.removeRange(0, end + 2);
            controller.add(frame);
          },
          onError: (Object error) {
            if (controller.isClosed) return;
            controller
              ..addError(error)
              ..close();
          },
          onDone: () {
            if (!controller.isClosed) controller.close();
          },
          cancelOnError: true,
        );
      } catch (error) {
        if (controller.isClosed) return;
        controller
          ..addError(error)
          ..close();
      }
    }();
  };

  controller.onPause = () => source?.pause();
  controller.onResume = () => source?.resume();
  controller.onCancel = teardown;

  return controller.stream;
}

int _indexOfStart(List<int> buffer) {
  for (var i = 0; i < buffer.length - 1; i++) {
    if (buffer[i] == 0xFF && buffer[i + 1] == 0xD8) return i;
  }
  return -1;
}

int _indexOfEnd(List<int> buffer, int from) {
  for (var i = from + 2; i < buffer.length - 1; i++) {
    if (buffer[i] == 0xFF && buffer[i + 1] == 0xD9) return i;
  }
  return -1;
}
