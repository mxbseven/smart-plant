#!/usr/bin/env python3
"""Веб-камера -> MJPEG для Smart Plant.

Снимает видео с веб-камеры компьютера и отдаёт его приложению
по локальной сети потоком MJPEG:

    GET http://<IP-компьютера>:8081/stream

Запуск:
    pip install opencv-python
    python tools/webcam_stream.py               # камера с индексом 0
    python tools/webcam_stream.py --camera 1    # другая камера
    python tools/webcam_stream.py --width 960 --fps 20

В приложении во вкладке «Настройки» укажите адрес потока,
например http://192.168.1.5:8081/stream. Кадры идут в приложение
как есть, распознавание болезни выполняется на телефоне.
"""

import argparse
import socket
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

BOUNDARY = b'--frame'
JPEG_QUALITY = 80


class Frames:
    """Последний кадр камеры, общий для всех подключений."""

    def __init__(self):
        self._changed = threading.Condition()
        self._jpeg = None
        self._version = 0

    def put(self, jpeg):
        with self._changed:
            self._jpeg = jpeg
            self._version += 1
            self._changed.notify_all()

    def wait(self, since, timeout):
        """Кадр новее since и его номер, (None, since) при таймауте."""
        with self._changed:
            if self._version <= since:
                self._changed.wait(timeout)
            if self._version <= since:
                return None, since
            return self._jpeg, self._version


FRAMES = Frames()


def camera_reader(index, width, fps):
    """Читает камеру и кладёт кадры в общий буфер."""
    try:
        import cv2
    except ImportError:
        print('Не установлен opencv-python: pip install opencv-python')
        return

    while True:
        cap = cv2.VideoCapture(index)
        if not cap.isOpened():
            print('Камера {} не открылась. Повтор через 3 с'.format(index))
            time.sleep(3)
            continue

        print('Камера {} открыта'.format(index))
        if width:
            cap.set(cv2.CAP_PROP_FRAME_WIDTH, width)
        period = 1.0 / fps

        while True:
            started = time.time()
            ok, frame = cap.read()
            if not ok:
                break
            if width and frame.shape[1] != width:
                height = int(frame.shape[0] * width / frame.shape[1])
                frame = cv2.resize(frame, (width, height))
            ok, encoded = cv2.imencode(
                '.jpg', frame, [cv2.IMWRITE_JPEG_QUALITY, JPEG_QUALITY])
            if ok:
                FRAMES.put(encoded.tobytes())
            left = period - (time.time() - started)
            if left > 0:
                time.sleep(left)

        cap.release()
        print('Поток камеры прерван. Повтор через 3 с')
        time.sleep(3)


STATUS_PAGE = """<!doctype html>
<html lang="ru">
<head>
<meta charset="utf-8">
<title>Smart Plant: веб-камера</title>
<style>
  body { font-family: system-ui, sans-serif; background: #ffffff;
         color: #111111; margin: 40px auto; max-width: 460px; }
  h1 { font-size: 18px; font-weight: 600; }
  img { width: 100%; border: 1px solid #e5e5e5; border-radius: 8px; }
  .muted { color: #777777; font-size: 12px; margin-top: 16px; }
</style>
</head>
<body>
<h1>Веб-камера</h1>
<img src="/stream" alt="поток веб-камеры">
<p class="muted">Тот же поток видит приложение Smart Plant.
Адрес в настройках: <b id="url">...</b></p>
<script>
  document.getElementById('url').textContent =
    location.origin + '/stream';
</script>
</body>
</html>
"""


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        path = self.path.split('?', 1)[0]
        if path == '/stream':
            self._stream()
        elif path == '/snapshot.jpg':
            self._snapshot()
        elif path in ('/', '/index.html'):
            self._send(200, 'text/html; charset=utf-8',
                       STATUS_PAGE.encode('utf-8'))
        else:
            self._send(404, 'application/json; charset=utf-8',
                       b'{"error": "not found"}')

    def _stream(self):
        self.send_response(200)
        self.send_header(
            'Content-Type', 'multipart/x-mixed-replace; boundary=frame')
        self.send_header('Cache-Control', 'no-cache')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.end_headers()

        version = 0
        try:
            while True:
                jpeg, version = FRAMES.wait(version, timeout=5)
                if jpeg is None:
                    # Камера молчит: клиент сам переподключится.
                    continue
                self.wfile.write(BOUNDARY)
                self.wfile.write(
                    b'\r\nContent-Type: image/jpeg\r\nContent-Length: ')
                self.wfile.write(str(len(jpeg)).encode('ascii'))
                self.wfile.write(b'\r\n\r\n')
                self.wfile.write(jpeg)
                self.wfile.write(b'\r\n')
                self.wfile.flush()
        except (BrokenPipeError, ConnectionResetError):
            return

    def _snapshot(self):
        jpeg, _ = FRAMES.wait(0, timeout=3)
        if jpeg is None:
            self._send(503, 'application/json; charset=utf-8',
                       b'{"error": "kamera ne gotova"}')
            return
        self._send(200, 'image/jpeg', jpeg)

    def _send(self, status, content_type, body):
        self.send_response(status)
        self.send_header('Content-Type', content_type)
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        # Приложение читает поток постоянно, лог только мешает.
        pass


def lan_ip():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        sock.connect(('8.8.8.8', 80))
        return sock.getsockname()[0]
    except OSError:
        return '127.0.0.1'
    finally:
        sock.close()


def main():
    parser = argparse.ArgumentParser(
        description='Веб-камера -> MJPEG для Smart Plant')
    parser.add_argument(
        '--camera', type=int, default=0,
        help='индекс камеры, по умолчанию 0')
    parser.add_argument(
        '--width', type=int, default=640,
        help='ширина кадра, по умолчанию 640')
    parser.add_argument(
        '--fps', type=int, default=15,
        help='кадров в секунду, по умолчанию 15')
    parser.add_argument(
        '--http-port', type=int, default=8081,
        help='порт HTTP, по умолчанию 8081')
    args = parser.parse_args()

    threading.Thread(
        target=camera_reader,
        args=(args.camera, args.width, args.fps),
        daemon=True,
    ).start()

    ip = lan_ip()
    port = args.http_port
    server = ThreadingHTTPServer(('0.0.0.0', port), Handler)
    print('Веб-камера запущена: http://{}:{}'.format(ip, port))
    print('Поток для приложения: http://{}:{}/stream'.format(ip, port))
    print('Проверка в браузере:   http://{}:{}'.format(ip, port))
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print('\nПоток остановлен')


if __name__ == '__main__':
    main()
