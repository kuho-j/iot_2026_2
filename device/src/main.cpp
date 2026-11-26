#include <Arduino.h>
#include "Bluetooth.hpp"

double i = 0.0;

void setup() {
    Serial.begin(115200);
    while(!Serial) {}

    Serial.printf("starting BLE\n");
    NimBLEDevice::init("ESP32");
    startBLE();

}

void loop() {
    i += 0.2;
    sendFloat(i);
    delay(1000);
}