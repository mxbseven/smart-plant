import 'dart:async';
import 'dart:typed_data';

/// Чтение MJPEG-потока камеры доступно только там, где есть dart:io.
///
/// На веб-платформе поток не открывается: приложение показывает
/// сообщение об ошибке с кнопкой переподключения.
Stream<Uint8List> openMjpegStream(String url) {
  return Stream<Uint8List>.error(
    UnsupportedError(
      'Просмотр потока камеры доступен в мобильном приложении',
    ),
  );
}
