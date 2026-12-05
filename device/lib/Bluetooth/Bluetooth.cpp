#include "Bluetooth.hpp"

// 데이터 보낼 때 형식 통일 필요

// 초기화
float orientationChr, servoChr = 0.0f;

// callbacks
static ServerCallbacks serverCallbacks;
static CharacteristicCallbacks orientationServerCallbacks(&orientationChr);
static CharacteristicCallbacks orientationClientCallbacks(&servoChr);

// service
static NimBLEService* orientationService;

// characteristics
static NimBLECharacteristic* orientationServerCharacteristic;
static NimBLECharacteristic* orientationClientCharacteristic;

// descriptors
static NimBLEDescriptor* orientationServerUserDescriptor;
static NimBLEDescriptor* orientationClientUserDescriptor;

// advertising
static NimBLEAdvertising* advertising;

// must call after Serial.begin();, NimBLEDevice::init();
// start BLE: server, service, characteristics, descriptors.
void startBLE() {
    if(!Serial) return;
    if(!NimBLEDevice::isInitialized()) return;

    NimBLEServer* orientationServer = NimBLEDevice::createServer();
    orientationService = orientationServer->createService(SERVICE_UUID);
    orientationServer->setCallbacks(&serverCallbacks);

    orientationServerCharacteristic = 
        orientationService->createCharacteristic(ORIENTATION_SERVER_CHARACTERISTIC_UUID, NIMBLE_PROPERTY::READ | NIMBLE_PROPERTY::NOTIFY);
    orientationServerCharacteristic->setCallbacks(&orientationServerCallbacks);
    orientationClientCharacteristic =
        orientationService->createCharacteristic(ORIENTATION_CLIENT_CHARACTERISTIC_UUID, NIMBLE_PROPERTY::WRITE);
    orientationClientCharacteristic->setCallbacks(&orientationClientCallbacks);

    orientationServerUserDescriptor =
        orientationServerCharacteristic->createDescriptor("2901", NIMBLE_PROPERTY::READ);
    orientationClientUserDescriptor =
        orientationClientCharacteristic->createDescriptor("2901", NIMBLE_PROPERTY::READ);

    orientationServerUserDescriptor -> setValue("Orientation");
    orientationClientUserDescriptor -> setValue("Servo");

    orientationServer -> start();

    advertising = NimBLEDevice::getAdvertising();
    advertising->setName("ESP32");
    advertising->addServiceUUID(orientationService->getUUID());
    advertising->start();
    Serial.printf("Advertising Started\n");
}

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

void CharacteristicCallbacks::onRead(NimBLECharacteristic* Characteristic, NimBLEConnInfo& connInfo) {
    std::vector<uint8_t> transmittedData = Characteristic -> getValue();
    if (transmittedData.size() >= 4) {
        memcpy(data, transmittedData.data(), sizeof(float));
    Serial.printf("client reads characteristic %s\nvalue: %.4f\n",
        Characteristic->getDescriptorByUUID("2901")->getValue().c_str(),
        *data);
    }
    
    else {
        Serial.printf("clients read characteristic %s\ntransmitted data is not float type (list of uint_8): %s",
        Characteristic->getDescriptorByUUID("2901")->getValue().c_str(),
        Characteristic->getValue().c_str());
    }
    
}
void CharacteristicCallbacks::onWrite(NimBLECharacteristic* Characteristic, NimBLEConnInfo& connInfo) {
    // decode
    std::vector<uint8_t> receivedData = Characteristic -> getValue();
    // 4바이트 이상 수신되었다면
    if (receivedData.size() >= 4) {
        memcpy(data, receivedData.data(), sizeof(float));

    Serial.printf("client writes characteristic %s\nvalue: %.4f\n",
        Characteristic->getDescriptorByUUID("2901")->getValue().c_str(),
        *data);
    }
    else {
    Serial.printf("error when client writes characteristic %s\n",
        Characteristic->getDescriptorByUUID("2901")->getValue().c_str());
    }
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
void _sendFloat(float message, NimBLEServer* server, NimBLECharacteristic* characteristic) {
    if(server->getConnectedCount()) {
        characteristic->setValue(message);
        characteristic->notify();
    }
}

void sendFloat(float message) {
    _sendFloat(message, NimBLEDevice::getServer(), orientationServerCharacteristic);
}

float getData() {
    return orientationClientCallbacks.getData();
}