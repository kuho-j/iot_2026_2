#include <Preferences.h>
#include "BNO055.hpp"

Preferences prefs;

bool getSavedCalibration(adafruit_bno055_offsets_t& offsets) {
    if (!prefs.begin("bno055", true)) return false;

    bool success = prefs.getBytesLength("offsets") == sizeof(offsets);

    if (success) {
        success = prefs.getBytes(
            "offsets", &offsets, sizeof(offsets)
        ) == sizeof(offsets);
    }

    prefs.end();

    return success;
}

adafruit_bno055_offsets_t offsets;

void setup() {
    Serial.begin(115200);
    Wire.begin(6, 5);
    startBNO(Wire);
    adafruit_bno055_offsets_t offsets;

    if (getSavedCalibration(offsets)) {
    bno.setSensorOffsets(offsets);
    Serial.println("Calibration restored.");
    Serial.printf("%d %d %d\n%d %d %d\n%d %d %d\n%d\n%d\n",
    offsets.accel_offset_x, offsets.accel_offset_y, offsets.accel_offset_z,
    offsets.mag_offset_x, offsets.mag_offset_y, offsets.mag_offset_z,
    offsets.gyro_offset_x, offsets.gyro_offset_y, offsets.gyro_offset_z,
    offsets.accel_radius,
    offsets.mag_radius);
}
}
void loop() {}