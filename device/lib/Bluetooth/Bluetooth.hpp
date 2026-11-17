#ifndef BLUETOOTH
#define BLUETOOTH

#include <Arduino.h>
#include <NimBLEDevice.h>

extern NimBLEServer* orientationServer;

class ServerCallbacks : public NimBLEServerCallbacks{
    void onConnect(NimBLEServer* server, NimBLEConnInfo& connInfo) override;
    void onDisconnect(NimBLEServer* server, NimBLEConnInfo& connInfo, int reason) override;
    void onMTUChange(uint16_t MTU, NimBLEConnInfo& connInfo) override;   

    // 보안 관련 내용은 뺌
};

class CharacteristicCallbacks : public NimBLECharacteristicCallbacks{
    // read는 필요없을듯
    // void onRead(NimBLECharacteristic* Characteristic, NimBLEConnInfo& connInfo) override;
    void onWrite(NimBLECharacteristic* Characteristic, NimBLEConnInfo& connInfo) override;
    void onStatus(NimBLECharacteristic* Characteristic, int code) override;
    void onSubscribe(NimBLECharacteristic* Characteristic, NimBLEConnInfo& connInfo, uint16_t subValue) override;
};

void startBLE();

void sendFloat(float message);

#endif