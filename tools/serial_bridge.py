#!/usr/bin/env python3
"""Мост Arduino -> HTTP для Smart Plant.

Читает показания температуры и влажности с COM-порта и отдаёт их
приложению по локальной сети:

    GET http://<IP-компьютера>:8080/api/sensors
    {"soil": null, "temp": 24.5, "humidity": 57, "source": "usb"}

Запуск:
    pip install pyserial
    python tools/serial_bridge.py                 # порт подбирается сам
    python tools/serial_bridge.py --serial COM3    # конкретный порт
    python tools/serial_bridge.py --sim           # без платы, для проверки
"""

import argparse
import json
import random
import re
import socket
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

NUMBER = r'[-+]?\d+(?:[.,]\d+)?'


class Readings:
    """Последние показания, доступные из HTTP-потока."""

    def __init__(self):
        self._lock = threading.Lock()
        self._data = {'soil': None, 'temp': None, 'humidity': None}
        self._updated = None

    def set(self, temp, humidity, soil=None):
        with self._lock:
            if temp is not None:
                self._data['temp'] = round(temp, 1)
            if humidity is not None:
                self._data['humidity'] = int(round(humidity))
            if soil is not None:
                self._data['soil'] = int(round(soil))
            self._updated = time.time()

    def payload(self):
        """Ответ для приложения или None, пока показаний нет."""
        with self._lock:
            if self._updated is None:
                return None
            out = dict(self._data)
            out['source'] = 'usb'
            out['age'] = round(time.time() - self._updated, 1)
            return out


READINGS = Readings()


def _to_float(value):
    if value is None:
        return None
    try:
        return float(str(value).replace(',', '.'))
    except ValueError:
        return None


def _first(mapping, *keys):
    for key in keys:
        if key in mapping:
            return mapping[key]
    return None


def parse_line(line):
    """Разбирает строку платы: JSON, пары ключ=значение или два числа."""
    line = line.strip()
    if not line:
        return None

    try:
        data = json.loads(line)
    except ValueError:
        data = None
    if isinstance(data, dict):
        temp = _to_float(_first(data, 'temp', 'temperature', 't'))
        humidity = _to_float(_first(data, 'humidity', 'hum', 'h'))
        if temp is None and humidity is None:
            return None
        return temp, humidity

    pairs = dict(re.findall(r'([A-Za-z]+)\s*[:=]\s*(' + NUMBER + ')', line))
    if pairs:
        lowered = {key.lower(): value for key, value in pairs.items()}
        temp = _to_float(_first(lowered, 'temp', 'temperature', 't'))
        humidity = _to_float(_first(lowered, 'humidity', 'hum', 'h'))
        if temp is not None or humidity is not None:
            return temp, humidity

    numbers = re.findall(NUMBER, line)
    if len(numbers) >= 2:
        return _to_float(numbers[0]), _to_float(numbers[1])
    return None


def find_serial_port():
    from serial.tools import list_ports

    ports = list(list_ports.comports())
    hints = ('arduino', 'ch340', 'ch341', 'cp210', 'usb serial',
             'usb-serial', 'ftdi')
    for port in ports:
        info = '{} {}'.format(port.description, port.manufacturer or '').lower()
        if any(hint in info for hint in hints):
            return port.device
    return ports[0].device if ports else None


def serial_reader(port_name, baud):
    import serial

    while True:
        try:
            with serial.Serial(port_name, baud, timeout=1) as port:
                print('Порт {} открыт, {} бод'.format(port_name, baud))
                while True:
                    raw = port.readline()
                    if not raw:
                        continue
                    parsed = parse_line(raw.decode('utf-8', errors='replace'))
                    if parsed:
                        READINGS.set(*parsed)
        except Exception as error:  # noqa: BLE001 - показываем ошибку порта
            print('Нет связи с {}: {}. Повтор через 3 с'.format(
                port_name, error))
            time.sleep(3)


def sim_reader():
    temp = 24.0
    humidity = 55.0
    print('Режим имитации: показания меняются без платы')
    while True:
        temp = min(40.0, max(10.0, temp + random.uniform(-0.4, 0.4)))
        humidity = min(95.0, max(20.0, humidity + random.uniform(-2, 2)))
        READINGS.set(temp, humidity)
        time.sleep(2)


STATUS_PAGE = """<!doctype html>
<html lang="ru">
<head>
<meta charset="utf-8">
<title>Smart Plant: мост Arduino</title>
<style>
  body { font-family: system-ui, sans-serif; background: #ffffff;
         color: #111111; margin: 40px auto; max-width: 420px; }
  h1 { font-size: 18px; font-weight: 600; }
  .row { display: flex; justify-content: space-between; padding: 10px 0;
         border-bottom: 1px solid #e5e5e5; font-size: 14px; }
  .value { font-weight: 600; }
  .muted { color: #777777; font-size: 12px; margin-top: 16px; }
</style>
</head>
<body>
<h1>Показания Arduino</h1>
<div class="row"><span>Температура</span>
  <span class="value" id="temp">...</span></div>
<div class="row"><span>Влажность</span>
  <span class="value" id="humidity">...</span></div>
<div class="row"><span>Последнее обновление</span>
  <span class="value" id="age">...</span></div>
<p class="muted">Эта страница нужна для проверки. Приложение Smart Plant
берёт те же показания на /api/sensors.</p>
<script>
async function tick() {
  try {
    const response = await fetch('/api/sensors');
    const data = await response.json();
    if (response.ok) {
      document.getElementById('temp').textContent = data.temp + ' °C';
      document.getElementById('humidity').textContent = data.humidity + ' %';
      document.getElementById('age').textContent = data.age + ' с назад';
    }
  } catch (error) {
    // Мост перезапускается, ждём следующей попытки.
  }
}
tick();
setInterval(tick, 2000);
</script>
</body>
</html>
"""


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        path = self.path.split('?', 1)[0]
        if path == '/api/sensors':
            payload = READINGS.payload()
            if payload is None:
                self._send_json(503, {'error': 'нет данных от Arduino'})
            else:
                self._send_json(200, payload)
        elif path in ('/', '/index.html'):
            self._send_html(STATUS_PAGE)
        else:
            self._send_json(404, {'error': 'not found'})

    def _send_json(self, status, payload):
        body = json.dumps(payload, ensure_ascii=False).encode('utf-8')
        self.send_response(status)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _send_html(self, page):
        body = page.encode('utf-8')
        self.send_response(200)
        self.send_header('Content-Type', 'text/html; charset=utf-8')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        # Приложение опрашивает раз в 3 секунды, лог только мешает.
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
        description='Мост Arduino -> HTTP для Smart Plant')
    parser.add_argument(
        '--serial', help='COM-порт, например COM3 (по умолчанию ищется сам)')
    parser.add_argument(
        '--baud', type=int, default=9600,
        help='скорость порта, по умолчанию 9600')
    parser.add_argument(
        '--http-port', type=int, default=8080,
        help='порт HTTP, по умолчанию 8080')
    parser.add_argument(
        '--sim', action='store_true',
        help='показания без платы, для проверки приложения')
    args = parser.parse_args()

    if args.sim:
        threading.Thread(target=sim_reader, daemon=True).start()
    else:
        try:
            import serial  # noqa: F401
        except ImportError:
            print('Не установлен pyserial: pip install pyserial')
            sys.exit(1)
        port_name = args.serial or find_serial_port()
        if not port_name:
            print('Arduino не найдена. Укажите порт: --serial COM3')
            sys.exit(1)
        threading.Thread(
            target=serial_reader, args=(port_name, args.baud),
            daemon=True).start()

    ip = lan_ip()
    port = args.http_port
    server = ThreadingHTTPServer(('0.0.0.0', port), Handler)
    print('Мост запущен: http://{}:{}'.format(ip, port))
    print('В приложении укажите IP: {}'.format(ip))
    print('Показания в браузере: http://{}:{}'.format(ip, port))
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print('\nМост остановлен')


if __name__ == '__main__':
    main()
