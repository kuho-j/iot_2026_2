#include "Servo.hpp"

Servo servo;

void startServo(int pin) {
    servo.setPeriodHertz(50);
    servo.attach(pin, 500, 2400);
}