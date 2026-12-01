import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Размер стороны входного тензора модели.
const int kModelInputSize = 224;

/// Готовит байты фото для модели: центральный кроп в квадрат
/// [kModelInputSize] на [kModelInputSize] и каналы RGB в диапазоне 0-255.
///
/// Модель обучена на сырых пикселях без нормализации, поэтому значения
/// не приводятся к 0-1. Альфа-канал не используется.
///
/// Топ-уровневая функция, чтобы её можно было вынести в изолят
/// через `compute`.
Uint8List prepareModelInput(Uint8List photoBytes) {
  final decoded = img.decodeImage(photoBytes);
  if (decoded == null) {
    throw FormatException('Фото не удалось прочитать', photoBytes.length);
  }

  final square = img.copyResizeCropSquare(
    decoded,
    size: kModelInputSize,
    interpolation: img.Interpolation.linear,
  );

  final buffer = Float32List(kModelInputSize * kModelInputSize * 3);
  var index = 0;
  for (var y = 0; y < kModelInputSize; y++) {
    for (var x = 0; x < kModelInputSize; x++) {
      final pixel = square.getPixel(x, y);
      buffer[index++] = pixel.rNormalized * 255;
      buffer[index++] = pixel.gNormalized * 255;
      buffer[index++] = pixel.bNormalized * 255;
    }
  }
  return buffer.buffer.asUint8List();
}
