// Smart Plant: показания датчика по Bluetooth Low Energy.
//
// Плата рекламирует сервис и каждые 2 секунды шлёт JSON
// на характеристику показаний:
//   {"temp":24.5,"humidity":57}
// Приложение само находит ESP32-Plant, подписывается на
// характеристику и обновляет показания, Wi-Fi не нужен.
//
// Прошивка работает на ядрах ESP32 3.x (BLEDevice.h) и 4.x
// (новый API BLE.h): ядро 4.0 удалило старую библиотеку.
//
// Проводка DHT11/DHT22:
//   VCC  -> 5V (или 3V3)
//   GND  -> GND
//   DATA -> GPIO4
//
// Библиотеки менеджера Arduino: "DHT sensor library" (Adafruit)
// и "Adafruit Unified Sensor". Плата в Arduino IDE: ESP32 Dev Module.
//
// Датчик не ответил: пакет не шлётся, приложение честно показывает
// время последнего обновления и подсвечивает показания жёлтым.

#include <Arduino.h>
#include <DHT.h>

#if ESP_ARDUINO_VERSION_MAJOR >= 4
#include <BLE.h>
#else
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>
#endif

#define SERVICE_UUID        "4fafc201-1fb5-459e-8fcc-c5c9c331914b"
#define CHARACTERISTIC_UUID "beb5483e-36e1-4688-b7f5-ea07361b26a8"
#define DEVICE_NAME         "ESP32-Plant"

#define DHTPIN 4
#define DHTTYPE DHT22    // для DHT11 поменять на DHT11
#define INTERVAL_MS 2000

DHT dht(DHTPIN, DHTTYPE);

bool deviceConnected = false;

#if ESP_ARDUINO_VERSION_MAJOR >= 4

// ---- Ядро ESP32 4.x: новый API BLE ----
BLECharacteristic notifyChr;

#else

// ---- Ядро ESP32 3.x: классический API BLE ----
BLEServer *pServer = NULL;
BLECharacteristic *pCharacteristic = NULL;
bool oldDeviceConnected = false;

class ServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer *server) { deviceConnected = true; }
  void onDisconnect(BLEServer *server) { deviceConnected = false; }
};

#endif

void setup() {
  Serial.begin(115200);
  dht.begin();

#if ESP_ARDUINO_VERSION_MAJOR >= 4

  if (!BLE.begin(DEVICE_NAME)) {
    Serial.println("BLE: begin failed");
    while (true) {
      delay(1000);
    }
  }

  BLEServer server = BLE.createServer();
  server.onConnect([](BLEServer s, const BLEConnInfo &conn) {
    deviceConnected = true;
  });
  server.onDisconnect([](BLEServer s, const BLEConnInfo &conn, uint8_t reason) {
    deviceConnected = false;
    BLE.startAdvertising();
    Serial.println("BLE: advertising restarted");
  });

  BLEService svc = server.createService(SERVICE_UUID);
  notifyChr = svc.createCharacteristic(
      CHARACTERISTIC_UUID,
      BLEProperty::Read | BLEProperty::Notify,
      BLEPermission::ReadOpen);

  if (!server.start()) {
    Serial.println("BLE: server start failed");
    while (true) {
      delay(1000);
    }
  }

  BLEAdvertising adv = BLE.getAdvertising();
  adv.addServiceUUID(SERVICE_UUID);
  if (!adv.start()) {
    Serial.println("BLE: advertising start failed");
    while (true) {
      delay(1000);
    }
  }
  Serial.println("BLE: advertising as ESP32-Plant");

#else

  BLEDevice::init(DEVICE_NAME);
  pServer = BLEDevice::createServer();
  pServer->setCallbacks(new ServerCallbacks());

  BLEService *pService = pServer->createService(SERVICE_UUID);
  pCharacteristic = pService->createCharacteristic(
      CHARACTERISTIC_UUID,
      BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY);
  // CCCD 0x2902: без него телефон не включит уведомления.
  pCharacteristic->addDescriptor(new BLE2902());
  pService->start();

  BLEAdvertising *pAdvertising = BLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_UUID);
  pAdvertising->setScanResponse(true);
  BLEDevice::startAdvertising();
  Serial.println("BLE: advertising as ESP32-Plant");

#endif
}

void loop() {
  const float temp = dht.readTemperature();
  const float humidity = dht.readHumidity();

  // Показания датчика видны и без телефона: откройте Serial
  // Monitor на 115200, значения печатаются каждые 2 секунды.
  if (isnan(temp) || isnan(humidity)) {
    Serial.println("DHT: reading failed, check wiring");
  } else {
    Serial.printf("DHT: temperature %.1f C, humidity %.0f %%\n",
                  temp, humidity);
  }

  if (deviceConnected && !isnan(temp) && !isnan(humidity)) {
    char packet[64];
    snprintf(packet, sizeof(packet), "{\"temp\":%.1f,\"humidity\":%.0f}",
             temp, humidity);
#if ESP_ARDUINO_VERSION_MAJOR >= 4
    notifyChr.setValue((const uint8_t *)packet, strlen(packet));
    notifyChr.notify();
#else
    pCharacteristic->setValue((uint8_t *)packet, strlen(packet));
    pCharacteristic->notify();
#endif
  }

#if ESP_ARDUINO_VERSION_MAJOR < 4
  // Перезапуск рекламы после разрыва (в 4.x это делает onDisconnect).
  if (!deviceConnected && oldDeviceConnected) {
    delay(500);  // стек освобождает соединение перед новым рекламным пакетом
    BLEDevice::startAdvertising();
    Serial.println("BLE: advertising restarted");
    oldDeviceConnected = deviceConnected;
  }
  if (deviceConnected && !oldDeviceConnected) {
    oldDeviceConnected = deviceConnected;
  }
#endif

  delay(INTERVAL_MS);
}
