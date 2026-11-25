#include "esp32-hal-alloc-ble-mem.h"

#include <Arduino.h>

#include "Bluetooth.hpp"


void setup() {
    Serial.begin(115200);
    delay(1000);

    Serial.println("Starting BLE");

    startBLE();

}

void loop() {
}