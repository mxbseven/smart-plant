// Smart Plant: температура и влажность воздуха по USB.
//
// Плата шлёт в Serial по одной JSON-строке раз в 2 секунды:
//   {"temp":24.5,"humidity":57}
// Мост на компьютере (tools/serial_bridge.py) читает эту строку
// и отдаёт показания приложению по локальной сети.
//
// Проводка DHT11/DHT22:
//   VCC  -> 5V
//   GND  -> GND
//   DATA -> D2 (у большинства модулей уже есть встроенный
//          подтягивающий резистор, внешний не нужен)
//
// Скорость порта 9600. Если датчик другой, оставьте ту же схему
// вывода: печатайте строку с полями temp и humidity.

#include <DHT.h>

#define DHTPIN 2
#define DHTTYPE DHT11  // для DHT22 поменять на DHT22
#define INTERVAL_MS 2000

DHT dht(DHTPIN, DHTTYPE);

void setup() {
  Serial.begin(9600);
  dht.begin();
}

void loop() {
  const float temp = dht.readTemperature();
  const float humidity = dht.readHumidity();

  if (isnan(temp) || isnan(humidity)) {
    // Датчик не ответил: строка без показаний, мост её пропустит.
    Serial.println("{\"error\":\"dht\"}");
  } else {
    Serial.print("{\"temp\":");
    Serial.print(temp, 1);
    Serial.print(",\"humidity\":");
    Serial.print(humidity, 0);
    Serial.println("}");
  }

  delay(INTERVAL_MS);
}
