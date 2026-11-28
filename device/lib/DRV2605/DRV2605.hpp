#pragma once
#include <Wire.h>
#include <Adafruit_DRV2605.h>

extern Adafruit_DRV2605 drv;

void startDRV(TwoWire& wire);