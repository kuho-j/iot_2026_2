#include "BNO055.hpp"
#include <Preferences.h>

Preferences prefs;

bool calibrationSaved = false;

void loadCalibration() {
    adafruit_bno055_offsets_t offsets;

    prefs.begin("bno055", true);

    if (prefs.getBytesLength("offsets") == sizeof(offsets)) {
        if (prefs.getBytes("offsets", &offsets, sizeof(offsets))
            == sizeof(offsets)) {
            bno.setSensorOffsets(offsets);
            Serial.println("Calibration loaded.");
        }
    } else {
        Serial.println("No saved calibration.");
    }

    prefs.end();
}

void saveCalibration() {
    if (calibrationSaved) return;

    uint8_t sys, gyro, accel, mag;
    bno.getCalibration(&sys, &gyro, &accel, &mag);
    Serial.printf("%d, %d, %d, %d\n", sys, gyro, accel, mag);

    if (sys == 3 && gyro == 3 && accel == 3 && mag == 3) {
        adafruit_bno055_offsets_t offsets;

        if (!bno.getSensorOffsets(offsets)) return;

        if (!prefs.begin("bno055", false)) return;

        size_t written = prefs.putBytes(
            "offsets", &offsets, sizeof(offsets)
        );

        prefs.end();

        if (written == sizeof(offsets)) {
            calibrationSaved = true;
            Serial.println("Calibration saved.");
        }
    }
}

void setup() {
    Serial.begin(115200);
    Wire.begin(6, 5);
    startBNO(Wire);

    loadCalibration();
}

void loop() {
    saveCalibration();

    sensors_event_t event;
    bno.getEvent(&event);

    Serial.println(event.orientation.x);

    delay(100);
}