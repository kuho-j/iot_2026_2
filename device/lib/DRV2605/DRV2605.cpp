#include "DRV2605.hpp"

Adafruit_DRV2605 drv;

void startDRV(TwoWire& wire) {
    drv.begin(&wire);
    drv.useLRA();
    drv.setMode(0);

    // set Waveform to buzz 40%
    drv.setWaveform(0, 50);
    drv.setWaveform(1, 0);
}

