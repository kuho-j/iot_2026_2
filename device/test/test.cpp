#include <Arduino.h>
//#include "Bluetooth.hpp"
//#include "DRV2605.hpp"
//#include "BNO055.hpp"
#include "Servo.hpp"
#define SDA 1
#define SCL 2
#define SERVO_PIN 10

/*
bluetooth test code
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
*/

/*
testing I2C modules
*/
/*

void setup() {
    Serial.begin(115200);
    while (!Serial) {}
    Wire.begin(SDA, SCL);
    startBNO(Wire);
    startDRV(Wire);
    }

void loop() {
    drv.go();
    Serial.println(getOrientation_x());
    delay(1000);
}
*/

/*
testing servo motor
*/
void setup() {
    startServo(SERVO_PIN);   
}

void loop() {
    servo.write(0);
    delay(1000);
    servo.write(90);
    delay(1000);
}