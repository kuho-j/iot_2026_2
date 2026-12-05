#include <Arduino.h>
#include "Bluetooth.hpp"
#include "DRV2605.hpp"
#include "BNO055.hpp"
#include "Servo.hpp"
#define SDA 1
#define SCL 2
#define SERVO_PIN 10
#define UPDATE_RATE_MS 1000

unsigned long prevTime = 0;
int servoDegree;
int prevDegree = 0;
bool turnAround = false;
float deviceOrientation = 0.0;
float destinationOrientation = 0.0;

void setup() {
    Serial.begin(115200); // for debuging: 나중에 BLE에서 시리얼 없애기
    // BLE
    NimBLEDevice::init("ESP32");
    startBLE();
    // I2C
    Wire.begin(SDA, SCL);
    startBNO(Wire);
    startDRV(Wire);
    // servo
    startServo(SERVO_PIN);
}

void loop() {
    if (millis() - prevTime > UPDATE_RATE_MS) {
        if (!turnAround) prevDegree = servoDegree;
        deviceOrientation = getOrientation_x();
        destinationOrientation = getData();
        sendFloat(deviceOrientation);
        servoDegree = (static_cast<int>(destinationOrientation - deviceOrientation) + 360) % 360;

        // 만약 각도가 한번에 많이 바뀐다면 진동
        if (abs(servoDegree - prevDegree) > 180) {
            turnAround = true;
            drv.go();
            servo.write(prevDegree);
        }
        else{
            turnAround = false;
            servo.write(servoDegree);
        }
    }
}