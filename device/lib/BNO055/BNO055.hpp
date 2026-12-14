/*
추측항법 등의 보정은 제외함
센서의 x가 바라보는 각도 리턴
*/

#pragma once
#include <Wire.h>
#include <Adafruit_BNO055.h>


#define SAMPLE_RATE_MS 10

extern Adafruit_BNO055 bno;

void startBNO(TwoWire& wire);

float getOrientation_x();
