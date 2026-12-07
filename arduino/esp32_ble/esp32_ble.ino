// Smart Plant: показания датчика по Bluetooth Low Energy.
//
// Плата рекламирует сервис и каждые 2 секунды шлёт JSON
// на характеристику показаний:
//   {"temp":24.5,"humidity":57}
// Приложение само находит ESP32-Plant, подписывается на
// характеристику и обновляет показания, Wi-Fi не нужен.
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

#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>
#include <DHT.h>

#define SERVICE_UUID        "4fafc201-1fb5-459e-8fcc-c5c9c331914b"
#define CHARACTERISTIC_UUID "beb5483e-36e1-4688-b7f5-ea07361b26a8"
#define DEVICE_NAME         "ESP32-Plant"

#define DHTPIN 4
#define DHTTYPE DHT11    // для DHT22 поменять на DHT22
#define INTERVAL_MS 2000

DHT dht(DHTPIN, DHTTYPE);

BLEServer *pServer = NULL;
BLECharacteristic *pCharacteristic = NULL;
bool deviceConnected = false;
bool oldDeviceConnected = false;

class ServerCallbacks : public BLEServerCallbacks {
  void onConnect(BLEServer *server) { deviceConnected = true; }
  void onDisconnect(BLEServer *server) { deviceConnected = false; }
};

void setup() {
  Serial.begin(115200);
  dht.begin();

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
}

void loop() {
  const float temp = dht.readTemperature();
  const float humidity = dht.readHumidity();

  if (deviceConnected && !isnan(temp) && !isnan(humidity)) {
    char packet[64];
    snprintf(packet, sizeof(packet), "{\"temp\":%.1f,\"humidity\":%.0f}",
             temp, humidity);
    pCharacteristic->setValue((uint8_t *)packet, strlen(packet));
    pCharacteristic->notify();
  }

  if (!deviceConnected && oldDeviceConnected) {
    delay(500);  // стек освобождает соединение перед новым рекламным пакетом
    BLEDevice::startAdvertising();
    Serial.println("BLE: advertising restarted");
    oldDeviceConnected = deviceConnected;
  }
  if (deviceConnected && !oldDeviceConnected) {
    oldDeviceConnected = deviceConnected;
  }

  delay(INTERVAL_MS);
}
