#pragma once

#define SERVICE_UUID "33907fbc-f16f-40fe-8597-e5d29c528844"
#define ORIENTATION_CHARACTERISTIC_UUID "7092d54d-464d-4b76-a4c6-a1bbe5ed86b5"
#define SERVO_CHARACTERISTIC_UUID "053cb7e8-d2e7-40a6-b69b-5152a7eecc8c"

#include <Arduino.h>
#include <NimBLEDevice.h>


class ServerCallbacks : public NimBLEServerCallbacks{
public:
    void onConnect(NimBLEServer* server, NimBLEConnInfo& connInfo) override;
    void onDisconnect(NimBLEServer* server, NimBLEConnInfo& connInfo, int reason) override;
    void onMTUChange(uint16_t MTU, NimBLEConnInfo& connInfo) override;   

    // 보안 관련 내용은 뺌
};

class CharacteristicCallbacks : public NimBLECharacteristicCallbacks{
private:
    float* data;
public:
    CharacteristicCallbacks(float* data) : data(data) {}
    void onRead(NimBLECharacteristic* Characteristic, NimBLEConnInfo& connInfo) override;
    void onWrite(NimBLECharacteristic* Characteristic, NimBLEConnInfo& connInfo) override;
    void onStatus(NimBLECharacteristic* Characteristic, int code) override;
    void onSubscribe(NimBLECharacteristic* Characteristic, NimBLEConnInfo& connInfo, uint16_t subValue) override;
};

// characteristic의 값
extern float orientationChr, servoChr;

// callbacks
static ServerCallbacks serverCallbacks;
static CharacteristicCallbacks orientationCallbacks(&orientationChr);
static CharacteristicCallbacks servoCallbacks(&servoChr);

// service
static NimBLEService* orientationService;

// characteristics
static NimBLECharacteristic* orientationCharacteristic;
static NimBLECharacteristic* servoCharacteristic;

// descriptors
static NimBLEDescriptor* orientationUserDescriptor;
static NimBLEDescriptor* servoUserDescriptor;

// advertising
static NimBLEAdvertising* advertising;


inline void startBLE() {
    if(!Serial) return;

    Serial.printf("Starting NimBLE Server\n");
    NimBLEDevice::init("ESP32");
    NimBLEServer* orientationServer = NimBLEDevice::createServer();
    orientationService = orientationServer->createService(SERVICE_UUID);
    orientationServer->setCallbacks(&serverCallbacks);

    orientationCharacteristic = 
        orientationService->createCharacteristic(ORIENTATION_CHARACTERISTIC_UUID, NIMBLE_PROPERTY::READ | NIMBLE_PROPERTY::NOTIFY);
    orientationCharacteristic->setCallbacks(&orientationCallbacks);
    servoCharacteristic =
        orientationService->createCharacteristic(SERVO_CHARACTERISTIC_UUID, NIMBLE_PROPERTY::WRITE);
    servoCharacteristic->setCallbacks(&servoCallbacks);

    orientationUserDescriptor =
        orientationCharacteristic->createDescriptor("2901", NIMBLE_PROPERTY::READ);
    servoUserDescriptor =
        servoCharacteristic->createDescriptor("2901", NIMBLE_PROPERTY::READ);

    orientationUserDescriptor -> setValue("Orientation");
    servoUserDescriptor -> setValue("Servo");

    orientationServer -> start();

    advertising = NimBLEDevice::getAdvertising();
    advertising->setName("ESP32-Orientation Server");
    advertising->addServiceUUID(orientationService->getUUID());
    advertising->start();
    Serial.printf("Advertising Started\n");
}

void sendFloat(float message);
