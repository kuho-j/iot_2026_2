#include <Arduino.h>
#include "Bluetooth.hpp"
#include "DRV2605.hpp"
#include "BNO055.hpp"
#include "Servo.hpp"
#define SDA 6
#define SCL 5
#define SERVO_PIN 10
#define UPDATE_RATE_MS 10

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
        prevTime = millis();
        if (!turnAround) prevDegree = servoDegree;
        deviceOrientation = getOrientation_x();
        destinationOrientation = getData();
        sendFloat(deviceOrientation);
        servoDegree = (180 + 360 - static_cast<int>(destinationOrientation - deviceOrientation + 90 + 360) % 360) % 360;

        Serial.print(destinationOrientation);
        Serial.print(" ");
        Serial.println(deviceOrientation);

        // 만약 각도가 0~180도가 사이가 아니라면
        // 보정 후 진동
        
        if (servoDegree > 270) {
            servoDegree = 0;
            turnAround = true;
            drv.go();
        }
        else if (servoDegree > 180) {
            servoDegree = 180;
            turnAround = true;
            drv.go();
        }


        // 만약 각도가 한번에 많이 바뀐다면 진동
        if (abs(servoDegree - prevDegree) >= 180) {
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