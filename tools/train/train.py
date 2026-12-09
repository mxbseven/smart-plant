#!/usr/bin/env python3
"""Обучение модели распознавания болезней для Smart Plant.

Пайплайн рассчитан на Google Colab (бесплатный GPU) и делает всё
сам: качает открытые датасеты, обучает MobileNetV3, считает метрики
на реальных фото и экспортирует TFLite для приложения.

Данные:
    PlantVillage (Hugging Face, официальные сплиты) — студийные
    фото листьев, 38 классов, 43 596 train / 10 709 test.
    PlantDoc (GitHub) — реальные фото с поля, для честной
    проверки модели на том, что похоже на съёмку телефоном.

Запуск в Colab:
    git clone https://github.com/mxbseven/smart-plant.git
    %cd smart-plant
    !pip install -r tools/train/requirements.txt
    !python tools/train/train.py

Проверка пайплайна без скачивания данных и без GPU:
    python tools/train/train.py --dry-run

Результат (папка output/):
    plant_disease.tflite        — модель для приложения (dynamic range)
    plant_disease_int8.tflite   — то же с --int8 (внутри int8)
    class_names.txt             — порядок классов, как в assets/
    metrics.csv, confusion_matrix.csv, per_class.csv
    plantdoc_per_class.csv      — точность на реальных фото PlantDoc

После обучения скопируйте модель и подписи в приложение:
    cp output/plant_disease.tflite assets/models/plant_disease_int8.tflite
    cp output/class_names.txt assets/models/class_names.txt

Имя файла в коде приложения зафиксировано (plant_disease_int8.tflite),
поэтому файл копируется под ним даже в режиме dynamic range: на
устройство уходит тот формат, который реально экспортирован.
"""

import argparse
import csv
import os
import random
import shutil
import sys
import time
import urllib.request
import zipfile
from pathlib import Path

IMG_SIZE = 224
SEED = 42

PLANTVILLAGE_ZIP = (
    'https://huggingface.co/datasets/mohanty/PlantVillage/resolve/main/data.zip'
)
PLANTVILLAGE_SPLITS = (
    'https://huggingface.co/datasets/mohanty/PlantVillage/resolve/main/splits/'
)
PLANTDOC_ZIP = (
    'https://github.com/pratikkayal/PlantDoc-Dataset/archive/refs/heads/master.zip'
)

# Папки PlantDoc -> классы PlantVillage. Классы, которых нет в 38
# классах приложения (например, «пятнистость перца» на чужом
# растении), не сопоставляются и в оценку не попадают.
PLANTDOC_TO_VILLAGE = {
    'Apple Scab Leaf': 'Apple___Apple_scab',
    'Apple leaf': 'Apple___healthy',
    'Apple rust leaf': 'Apple___Cedar_apple_rust',
    'Bell_pepper leaf spot': 'Pepper,_bell___Bacterial_spot',
    'Bell_pepper leaf': 'Pepper,_bell___healthy',
    'Blueberry leaf': 'Blueberry___healthy',
    'Cherry leaf': 'Cherry_(including_sour)___healthy',
    'Corn Gray leaf spot': 'Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot',
    'Corn leaf blight': 'Corn_(maize)___Northern_Leaf_Blight',
    'Corn rust leaf': 'Corn_(maize)___Common_rust_',
    'Peach leaf': 'Peach___healthy',
    'Potato leaf early blight': 'Potato___Early_blight',
    'Potato leaf late blight': 'Potato___Late_blight',
    'Raspberry leaf': 'Raspberry___healthy',
    'Soyabean leaf': 'Soybean___healthy',
    'Squash Powdery mildew leaf': 'Squash___Powdery_mildew',
    'Strawberry leaf': 'Strawberry___Leaf_scorch',
    'Tomato Early blight leaf': 'Tomato___Early_blight',
    'Tomato Septoria leaf spot': 'Tomato___Septoria_leaf_spot',
    'Tomato leaf bacterial spot': 'Tomato___Bacterial_spot',
    'Tomato leaf late blight': 'Tomato___Late_blight',
    'Tomato leaf mosaic virus': 'Tomato___Tomato_mosaic_virus',
    'Tomato leaf yellow virus': 'Tomato___Tomato_Yellow_Leaf_Curl_Virus',
    'Tomato leaf': 'Tomato___healthy',
    'Tomato mold leaf': 'Tomato___Leaf_Mold',
    'Tomato two spotted spider mites leaf': 'Tomato___Spider_mites Two-spotted_spider_mite',
    'grape leaf black rot': 'Grape___Black_rot',
    'grape leaf': 'Grape___healthy',
}


def log(message):
    print(f'[{time.strftime("%H:%M:%S")}] {message}', flush=True)


def download(url, dest, expected_size=None):
    """Скачивает файл с прогрессом, пропускает уже готовый."""
    dest = Path(dest)
    if dest.exists() and (expected_size is None or dest.stat().st_size == expected_size):
        log(f'уже скачан: {dest.name} ({dest.stat().st_size} байт)')
        return dest

    dest.parent.mkdir(parents=True, exist_ok=True)
    tmp = dest.with_suffix(dest.suffix + '.part')
    log(f'скачиваю {url}')
    request = urllib.request.Request(url, headers={'User-Agent': 'smart-plant-train'})
    with urllib.request.urlopen(request, timeout=120) as response:
        total = int(response.headers.get('Content-Length') or 0)
        shown = 0
        last_report = 0
        with open(tmp, 'wb') as handle:
            while True:
                chunk = response.read(1 << 20)
                if not chunk:
                    break
                handle.write(chunk)
                shown += len(chunk)
                if shown - last_report >= 64 << 20:
                    last_report = shown
                    if total:
                        log(f'  {shown // (1 << 20)} / {total // (1 << 20)} МБ'
                            f' ({shown * 100 // total}%)')
                    else:
                        log(f'  {shown // (1 << 20)} МБ')
        if total and shown != total:
            raise SystemExit(
                f'скачано {shown} из {total} байт, повторите запуск')
    tmp.rename(dest)
    log(f'готово: {dest.name}')
    return dest


def ensure_plantvillage(data_dir):
    """Скачивает и распаковывает PlantVillage, возвращает путь к классам."""
    root = Path(data_dir)
    raw = root / 'raw' / 'color'
    if raw.is_dir() and any(raw.iterdir()):
        log(f'данные уже распакованы: {raw}')
        return root

    zip_path = download(PLANTVILLAGE_ZIP, root / 'data.zip')
    log('распаковываю raw/color (это занимает пару минут)')
    with zipfile.ZipFile(zip_path) as archive:
        members = [n for n in archive.namelist() if n.startswith('raw/color/')]
        archive.extractall(root, members=members)

    for split in ('color_train.txt', 'color_test.txt'):
        download(PLANTVILLAGE_SPLITS + split, root / 'splits' / split)
    return root


def read_split(path):
    """Строки сплита: пути вида raw/color/<Класс>/<файл>.JPG."""
    lines = Path(path).read_text(encoding='utf-8').splitlines()
    return [line.strip() for line in lines if line.strip()]


def load_class_names(path):
    lines = Path(path).read_text(encoding='utf-8').splitlines()
    names = [line.strip() for line in lines if line.strip()]
    if len(set(names)) != len(names):
        raise SystemExit(f'в {path} есть повторяющиеся классы')
    return names


def samples_from_split(split_lines, root, class_names, dataset_name):
    """(путь, метка) с проверкой, что классы совпадают с моделью."""
    index = {name: i for i, name in enumerate(class_names)}
    samples = []
    unknown = set()
    for line in split_lines:
        class_name = line.split('/')[-2] if '/' in line else ''
        if class_name not in index:
            unknown.add(class_name)
            continue
        samples.append((str(Path(root) / line), index[class_name]))

    if unknown:
        raise SystemExit(
            f'{dataset_name}: классы вне class_names.txt: {sorted(unknown)}'
        )
    found = {line.split('/')[-2] for line in split_lines}
    missing = set(class_names) - found
    if missing:
        raise SystemExit(f'{dataset_name}: нет данных по классам: {sorted(missing)}')
    log(f'{dataset_name}: {len(samples)} изображений, {len(found)} классов')
    return samples


def make_dry_run_data(root, class_names):
    """Синтетические картинки вместо скачивания: проверка пайплайна."""
    from PIL import Image

    root = Path(root)
    rng = random.Random(SEED)
    train_lines, test_lines = [], []
    for class_name in class_names:
        folder = root / 'raw' / 'color' / class_name
        folder.mkdir(parents=True, exist_ok=True)
        for i in range(6):
            color = (rng.randrange(256), rng.randrange(256), rng.randrange(256))
            image = Image.new('RGB', (64, 64), color)
            name = f'dry_{i}.jpg'
            image.save(folder / name, quality=90)
            line = f'raw/color/{class_name}/{name}'
            (train_lines if i < 4 else test_lines).append(line)
    (root / 'splits').mkdir(parents=True, exist_ok=True)
    (root / 'splits' / 'color_train.txt').write_text(
        '\n'.join(train_lines), encoding='utf-8')
    (root / 'splits' / 'color_test.txt').write_text(
        '\n'.join(test_lines), encoding='utf-8')
    log(f'dry-run: {len(train_lines)} train / {len(test_lines)} test синтетических')


def augment(image, label):
    """Съёмка телефоном отличается от студии: свет, шум, угол."""
    import tensorflow as tf

    image = tf.image.resize_with_crop_or_pad(image, IMG_SIZE + 32, IMG_SIZE + 32)
    image = tf.image.random_crop(image, size=[IMG_SIZE, IMG_SIZE, 3])
    image = tf.image.random_flip_left_right(image)
    image = tf.image.random_brightness(image, 0.18)
    image = tf.image.random_contrast(image, 0.8, 1.2)
    image = tf.image.random_saturation(image, 0.8, 1.25)
    image = tf.image.random_hue(image, 0.04)
    image = tf.clip_by_value(image, 0.0, 255.0)
    # Шум сенсора: телевизионная «соль» заметна на тёмных листьях.
    image += tf.random.normal(tf.shape(image), mean=0.0, stddev=3.0)
    return tf.clip_by_value(image, 0.0, 255.0), label


def load_image(path, label):
    import tensorflow as tf

    data = tf.io.read_file(path)
    image = tf.io.decode_image(data, channels=3, expand_animations=False)
    image.set_shape([None, None, 3])
    image = tf.cast(image, tf.float32)
    return image, label


def make_dataset(samples, class_names, batch, training, tf):
    """tf.data: чтение -> кадр 224 -> аугментации только на обучении."""
    paths = tf.constant([s[0] for s in samples])
    labels = tf.constant([s[1] for s in samples], dtype=tf.int32)

    ds = tf.data.Dataset.from_tensor_slices((paths, labels))
    if training:
        ds = ds.shuffle(buffer_size=min(len(samples), 8192), seed=SEED)
    ds = ds.map(load_image, num_parallel_calls=tf.data.AUTOTUNE)
    if training:
        ds = ds.map(augment, num_parallel_calls=tf.data.AUTOTUNE)
    else:
        ds = ds.map(
            lambda image, label: (tf.image.resize(image, [IMG_SIZE, IMG_SIZE]), label),
            num_parallel_calls=tf.data.AUTOTUNE,
        )
    return ds.batch(batch).prefetch(tf.data.AUTOTUNE)


def split_validation(samples, part=0.1):
    """10% обучающей выборки уходит в валидацию (ранний останов)."""
    rng = random.Random(SEED)
    shuffled = list(samples)
    rng.shuffle(shuffled)
    cut = max(1, int(len(shuffled) * part))
    return shuffled[cut:], shuffled[:cut]


def class_weights(samples, num_classes):
    """Веса для редких классов: Tomato в PlantVillage встречается
    на порядок чаще, и без взвешивания модель начинает его лепить."""
    counts = [0] * num_classes
    for _, label in samples:
        counts[label] += 1
    total = sum(counts)
    return {
        i: (total / (num_classes * count)) if count else 1.0
        for i, count in enumerate(counts)
    }


def build_model(num_classes, base_name, tf, keras):
    """MobileNetV3 с Rescaling внутри модели.

    Приложение отдаёт в модель сырые 0-255 RGB float32
    (см. prepareModelInput), поэтому нормализация до [-1, 1]
    для ImageNet-весов живёт внутри графа, а не в препроцессинге.
    """
    inputs = keras.Input(shape=(IMG_SIZE, IMG_SIZE, 3), name='raw_rgb')
    x = keras.layers.Rescaling(1.0 / 127.5, offset=-1.0)(inputs)

    backbone = keras.applications.__dict__[base_name](
        include_top=False,
        weights='imagenet',
        input_shape=(IMG_SIZE, IMG_SIZE, 3),
    )
    x = backbone(x)
    x = keras.layers.GlobalAveragePooling2D()(x)
    x = keras.layers.Dropout(0.2)(x)
    outputs = keras.layers.Dense(num_classes, activation='softmax')(x)

    model = keras.Model(inputs, outputs, name='plant_disease')
    # BatchNormalization размороженного backbone обучается на своём
    # батче и портит веса — в fine-tune они остаются замороженными.
    return model, backbone


def freeze_backbone(model, backbone, frozen, keras):
    backbone.trainable = not frozen
    for layer in backbone.layers:
        if isinstance(layer, keras.layers.BatchNormalization):
            layer.trainable = False


def fit(model, train_ds, val_ds, epochs, lr, weights, tf, keras, tag):
    model.compile(
        optimizer=keras.optimizers.Adam(learning_rate=lr),
        loss='sparse_categorical_crossentropy',
        metrics=['accuracy'],
    )
    callbacks = [
        keras.callbacks.EarlyStopping(
            monitor='val_accuracy', patience=4, restore_best_weights=True
        ),
        keras.callbacks.ReduceLROnPlateau(
            monitor='val_loss', factor=0.3, patience=2, min_lr=1e-7
        ),
    ]
    history = model.fit(
        train_ds,
        validation_data=val_ds,
        epochs=epochs,
        class_weight=weights,
        callbacks=callbacks,
        verbose=2,
    )
    best = max(history.history['val_accuracy'])
    log(f'{tag}: лучшая val_accuracy = {best:.4f}')
    return best


def confusion_matrix(predictions, labels, num_classes):
    matrix = [[0] * num_classes for _ in range(num_classes)]
    for predicted, label in zip(predictions, labels):
        matrix[label][predicted] += 1
    return matrix


def write_matrix(path, matrix, class_names):
    with open(path, 'w', newline='', encoding='utf-8') as handle:
        writer = csv.writer(handle)
        writer.writerow(['true\\pred'] + class_names)
        for name, row in zip(class_names, matrix):
            writer.writerow([name] + row)


def evaluate(model, samples, class_names, batch, tf, title, matrix_path=None):
    import numpy as np

    ds = make_dataset(samples, class_names, batch, False, tf)
    probabilities = model.predict(ds, verbose=0)
    predictions = probabilities.argmax(axis=1)
    labels = np.array([s[1] for s in samples])
    accuracy = float((predictions == labels).mean())
    log(f'{title}: accuracy = {accuracy:.4f} ({len(samples)} фото)')

    matrix = confusion_matrix(predictions.tolist(), labels.tolist(), len(class_names))
    if matrix_path:
        write_matrix(matrix_path, matrix, class_names)

    rows = []
    for i, name in enumerate(class_names):
        total = sum(matrix[i])
        if not total:
            continue
        hit = matrix[i][i]
        rows.append((name, hit, total, hit / total))
    return accuracy, rows


def evaluate_plantdoc(model, plantdoc_dir, class_names, batch, tf, out_dir):
    """Реальные фото с поля: та проверка, которая важна телефону."""
    root = Path(plantdoc_dir)
    test_dir = None
    for candidate in root.glob('*/test'):
        test_dir = candidate
        break
    if test_dir is None:
        log('папка test в PlantDoc не найдена, оценка пропущена')
        return None

    index = {name: i for i, name in enumerate(class_names)}
    samples, skipped = [], 0
    for folder in sorted(test_dir.iterdir()):
        if not folder.is_dir():
            continue
        target = PLANTDOC_TO_VILLAGE.get(folder.name)
        if target is None or target not in index:
            skipped += len(list(folder.glob('*')))
            continue
        for image in sorted(folder.iterdir()):
            if image.suffix.lower() in ('.jpg', '.jpeg', '.png'):
                samples.append((str(image), index[target]))
    if skipped:
        log(f'PlantDoc: {skipped} фото без пары в 38 классах пропущено')
    if not samples:
        log('PlantDoc: сопоставленных фото нет, оценка пропущена')
        return None

    accuracy, rows = evaluate(
        model, samples, class_names, batch, tf, 'PlantDoc (реальные фото)',
        matrix_path=os.path.join(out_dir, 'plantdoc_confusion_matrix.csv'),
    )
    with open(os.path.join(out_dir, 'plantdoc_per_class.csv'), 'w',
              newline='', encoding='utf-8') as handle:
        writer = csv.writer(handle)
        writer.writerow(['class', 'correct', 'total', 'accuracy'])
        for name, hit, total, value in rows:
            writer.writerow([name, hit, total, f'{value:.4f}'])
    return accuracy


def export_tflite(model, samples, class_names, args, tf, keras, out_dir):
    """TFLite с входом, который ждёт приложение: 224x224x3 float32
    в сырых 0-255 RGB, порядок классов из class_names.txt."""
    saved_dir = os.path.join(out_dir, 'saved_model')
    if os.path.isdir(saved_dir):
        shutil.rmtree(saved_dir)
    try:
        model.export(saved_dir)  # keras 3
    except Exception:
        tf.saved_model.save(model, saved_dir)

    converter = tf.lite.TFLiteConverter.from_saved_model(saved_dir)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]

    if args.int8:
        calibration = list(samples[:512])

        def representative():
            ds = make_dataset(calibration, class_names, 1, False, tf)
            for image, _ in ds:
                yield [image]

        converter.representative_dataset = representative
        converter.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS_INT8]
        converter.inference_input_type = tf.float32
        converter.inference_output_type = tf.float32

    blob = converter.convert()
    name = 'plant_disease_int8.tflite' if args.int8 else 'plant_disease.tflite'
    model_path = os.path.join(out_dir, name)
    with open(model_path, 'wb') as handle:
        handle.write(blob)
    log(f'модель: {model_path} ({len(blob) // 1024} КБ, '
        f'{"int8 внутри" if args.int8 else "dynamic range"})')

    labels_path = os.path.join(out_dir, 'class_names.txt')
    with open(labels_path, 'w', encoding='utf-8') as handle:
        handle.write('\n'.join(class_names) + '\n')
    return model_path, labels_path


def parse_args():
    parser = argparse.ArgumentParser(
        description='Обучение модели Smart Plant для Google Colab')
    parser.add_argument('--data-dir', default='plantvillage',
                        help='куда качать PlantVillage')
    parser.add_argument('--plantdoc-dir', default='plantdoc',
                        help='куда качать PlantDoc')
    parser.add_argument('--class-names', default='assets/models/class_names.txt',
                        help='порядок классов приложения')
    parser.add_argument('--output-dir', default='output')
    parser.add_argument('--base', default='MobileNetV3Small',
                        choices=['MobileNetV3Small', 'MobileNetV3Large'],
                        help='базовая архитектура ImageNet')
    parser.add_argument('--batch', type=int, default=64)
    parser.add_argument('--epochs-head', type=int, default=5,
                        help='эпохи с замороженной базой')
    parser.add_argument('--epochs-finetune', type=int, default=20,
                        help='эпохи дообучения')
    parser.add_argument('--lr-head', type=float, default=1e-3)
    parser.add_argument('--lr-finetune', type=float, default=1e-4)
    parser.add_argument('--int8', action='store_true',
                        help='квантовать внутренние веса в int8')
    parser.add_argument('--skip-plantdoc', action='store_true',
                        help='не качать и не считать оценку на PlantDoc')
    parser.add_argument('--no-class-weight', action='store_true',
                        help='не взвешивать классы по частоте')
    parser.add_argument('--install', action='store_true',
                        help='скопировать результат в assets/models/')
    parser.add_argument('--dry-run', action='store_true',
                        help='синтетические данные, проверка пайплайна')
    return parser.parse_args()


def main():
    args = parse_args()
    if args.dry_run and args.install:
        raise SystemExit('--install нельзя совмещать с --dry-run: '
                         'синтетическая модель затёрла бы рабочую '
                         'в assets/models/')

    # TensorFlow импортируется после разбора аргументов, чтобы
    # --help и --dry-run работали на машине без GPU-окружения.
    os.environ.setdefault('TF_CPP_MIN_LOG_LEVEL', '2')
    import tensorflow as tf
    from tensorflow import keras
    random.seed(SEED)
    tf.random.set_seed(SEED)

    out_dir = Path(args.output_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    class_names = load_class_names(args.class_names)
    log(f'классов из {args.class_names}: {len(class_names)}')
    if len(class_names) != 38:
        log('внимание: в приложении ожидается 38 классов PlantVillage')

    if args.dry_run:
        # Синтетическая проверка пайплайна: одна эпоха на каждом шаге.
        args.epochs_head = min(args.epochs_head, 1)
        args.epochs_finetune = min(args.epochs_finetune, 2)
        args.batch = min(args.batch, 16)
        data_root = out_dir / 'dry_run'
        make_dry_run_data(data_root, class_names)
    else:
        data_root = ensure_plantvillage(args.data_dir)

    train_lines = read_split(data_root / 'splits' / 'color_train.txt')
    test_lines = read_split(data_root / 'splits' / 'color_test.txt')
    train_samples = samples_from_split(
        train_lines, data_root, class_names, 'PlantVillage train')
    test_samples = samples_from_split(
        test_lines, data_root, class_names, 'PlantVillage test')

    train_samples, val_samples = split_validation(train_samples)
    log(f'валидация: {len(val_samples)} из обучающих')

    train_ds = make_dataset(train_samples, class_names, args.batch, True, tf)
    val_ds = make_dataset(val_samples, class_names, args.batch, False, tf)

    weights = None
    if not args.no_class_weight:
        weights = class_weights(train_samples, len(class_names))

    model, backbone = build_model(len(class_names), args.base, tf, keras)
    model.summary(print_fn=log)

    freeze_backbone(model, backbone, True, keras)
    log('шаг 1: прогрев головы на замороженной базе')
    fit(model, train_ds, val_ds, args.epochs_head, args.lr_head,
        weights, tf, keras, 'прогрев')

    freeze_backbone(model, backbone, False, keras)
    log('шаг 2: дообучение всей сети')
    fit(model, train_ds, val_ds, args.epochs_finetune, args.lr_finetune,
        weights, tf, keras, 'fine-tune')

    accuracy, rows = evaluate(
        model, test_samples, class_names, args.batch, tf,
        'PlantVillage test (студия)',
        matrix_path=str(out_dir / 'confusion_matrix.csv'))
    with open(out_dir / 'per_class.csv', 'w', newline='', encoding='utf-8') as handle:
        writer = csv.writer(handle)
        writer.writerow(['class', 'correct', 'total', 'accuracy'])
        for name, hit, total, value in rows:
            writer.writerow([name, hit, total, f'{value:.4f}'])

    plantdoc_accuracy = None
    if not args.skip_plantdoc and not args.dry_run:
        try:
            download(PLANTDOC_ZIP, Path(args.plantdoc_dir) / 'plantdoc.zip')
            with zipfile.ZipFile(Path(args.plantdoc_dir) / 'plantdoc.zip') as archive:
                archive.extractall(args.plantdoc_dir)
            plantdoc_accuracy = evaluate_plantdoc(
                model, args.plantdoc_dir, class_names, args.batch, tf, out_dir)
        except Exception as error:  # сеть в Colab иногда рвётся
            log(f'оценка на PlantDoc не удалась: {error}')

    model_path, labels_path = export_tflite(
        model, test_samples, class_names, args, tf, keras, out_dir)

    with open(out_dir / 'metrics.csv', 'w', newline='', encoding='utf-8') as handle:
        writer = csv.writer(handle)
        writer.writerow(['metric', 'value'])
        writer.writerow(['plantvillage_test_accuracy', f'{accuracy:.4f}'])
        if plantdoc_accuracy is not None:
            writer.writerow(['plantdoc_accuracy', f'{plantdoc_accuracy:.4f}'])
        writer.writerow(['classes', len(class_names)])
        writer.writerow(['quantization', 'int8' if args.int8 else 'dynamic_range'])

    if args.install:
        assets = Path('assets/models')
        assets.mkdir(parents=True, exist_ok=True)
        shutil.copy(model_path, assets / 'plant_disease_int8.tflite')
        shutil.copy(labels_path, assets / 'class_names.txt')
        log(f'скопировано в {assets}/ (классы и модель совпадают по порядку)')

    log(f'готово: PlantVillage {accuracy:.4f}'
        + (f', PlantDoc {plantdoc_accuracy:.4f}' if plantdoc_accuracy is not None else ''))
    if accuracy < 0.9:
        log('внимание: точность ниже 90% — проверьте, что запускали на GPU '
            '(Runtime → Change runtime type → GPU)')


if __name__ == '__main__':
    main()
