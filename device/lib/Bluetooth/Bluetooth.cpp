#include "Bluetooth.hpp"

// callbacks
static ServerCallbacks serverCallbacks;
static CharacteristicCallbacks chrCallbacks;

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

void ServerCallbacks::onConnect(NimBLEServer* server, NimBLEConnInfo& connInfo) {
    Serial.printf("Client conncected:\n%s", connInfo.toString().c_str());

    // connection handle, 최소 연결 인터벌, 최대 연결 인터벌, latency, 타임아웃
    server->updateConnParams(connInfo.getConnHandle(), 24, 48, 0, 180);
}

void ServerCallbacks::onDisconnect(NimBLEServer* server, NimBLEConnInfo& connInfo, int reason) {
    Serial.printf("Client disconnected - start advertising\n");
    NimBLEDevice::startAdvertising();
}

void ServerCallbacks::onMTUChange(uint16_t MTU, NimBLEConnInfo& connInfo) {
    Serial.printf("MTU updated: %u for connection ID: %u\n", MTU, connInfo.getConnHandle());
    NimBLEDevice::startAdvertising();
}

// for debug
void CharacteristicCallbacks::onRead(NimBLECharacteristic* Characteristic, NimBLEConnInfo& connInfo) {
    Serial.printf("characteristic %s\nread value: %s\n",
        Characteristic->getDescriptorByUUID("2901")->getValue().c_str(),
        Characteristic->getValue().c_str());
}
void CharacteristicCallbacks::onWrite(NimBLECharacteristic* Characteristic, NimBLEConnInfo& connInfo) {
    Serial.printf("characteristic %s\nwrite value: %s\n",
        Characteristic->getDescriptorByUUID("2901")->getValue().c_str(),
        Characteristic->getValue().c_str());
}

void CharacteristicCallbacks::onStatus(NimBLECharacteristic* Characteristic, int code) {
    Serial.printf("Notification/Indication return code: %d, %s\n", code, NimBLEUtils::returnCodeToString(code));
}
void CharacteristicCallbacks::onSubscribe(NimBLECharacteristic* Characteristic, NimBLEConnInfo& connInfo, uint16_t subValue) {
    std::string str  = "Client ID: ";
            str             += connInfo.getConnHandle();
            str             += " Address: ";
            str             += connInfo.getAddress().toString();
            if (subValue == 0) {
                str += " Unsubscribed to ";
            } else if (subValue == 1) {
                str += " Subscribed to notifications for ";
            } else if (subValue == 2) {
                str += " Subscribed to indications for ";
            } else if (subValue == 3) {
                str += " Subscribed to notifications and indications for ";
            }
            str += Characteristic->getDescriptorByUUID("2901")->getValue().c_str();

            Serial.printf("%s\n", str.c_str());
}


void startBLE() {
    if(!Serial) return;

    Serial.printf("Starting NimBLE Server\n");
    NimBLEDevice::init("ESP32");
    orientationServer = NimBLEDevice::createServer();
    orientationServer->setCallbacks(&serverCallbacks);

    orientationService = orientationServer->createService(SERVICE_UUID);

    orientationCharacteristic = 
        orientationService->createCharacteristic(ORIENTATION_CHARACTERISTIC_UUID, NIMBLE_PROPERTY::WRITE);
    orientationCharacteristic->setCallbacks(&chrCallbacks);
    servoCharacteristic =
        orientationService->createCharacteristic(SERVO_CHARACTERISTIC_UUID, NIMBLE_PROPERTY::READ);
    servoCharacteristic->setCallbacks(&chrCallbacks);

    orientationUserDescriptor =
        orientationCharacteristic->createDescriptor("2901", NIMBLE_PROPERTY::READ);
    servoUserDescriptor =
        servoCharacteristic->createDescriptor("2901", NIMBLE_PROPERTY::READ);

    orientationUserDescriptor -> setValue("Orientation");
    servoUserDescriptor -> setValue("Servo");

    advertising = NimBLEDevice::getAdvertising();
    advertising->setName("ESP32-Orientation Server");
    advertising->addServiceUUID(orientationService->getUUID());
    advertising->start();
    Serial.printf("Advertising Started\n");
}

void sendFloat(float message) {
    if(orientationServer->getConnectedCount()) {
        orientationCharacteristic->setValue(message);
        orientationCharacteristic->notify();
    }
}