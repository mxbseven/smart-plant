// Доступ к модели распознавания болезней.
//
// На платформах без интерпретатора TFLite (веб) подключается заглушка,
// которая сообщает, что распознавание недоступно.
export 'plant_classifier_stub.dart'
    if (dart.library.io) 'plant_classifier_io.dart';
