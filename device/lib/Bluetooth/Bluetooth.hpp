#pragma once
#define SERVICE_UUID "33907fbc-f16f-40fe-8597-e5d29c528844"
#define ORIENTATION_SERVER_CHARACTERISTIC_UUID "7092d54d-464d-4b76-a4c6-a1bbe5ed86b5"
#define ORIENTATION_CLIENT_CHARACTERISTIC_UUID "053cb7e8-d2e7-40a6-b69b-5152a7eecc8c"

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
    float getData() {return *data;}
};

void startBLE();

// send float value via orientation server characteristic
void sendFloat(float message);

// get data from orientation client characteristic
float getData();