#ifndef BNO055_HPP
#define BNO055_HPP
#include "BNO055.hpp"

Adafruit_BNO055 bno;

double xPos = 0, yPos = 0, headingVel = 0;
uint16_t BNO055_SAMPLERATE_DELAY_MS = 10; //how often to read data from the board
uint16_t PRINT_DELAY_MS = 500; // how often to print the data
uint16_t printCount = 0; //counter to avoid printing every 10MS sample


unsigned long tStart = 0;
sensors_event_t orientationEvent;

adafruit_bno055_offsets_t offsets = {
    .accel_offset_x = -12,
    .accel_offset_y = 8,
    .accel_offset_z = 15,

    .mag_offset_x = -120,
    .mag_offset_y = 230,
    .mag_offset_z = -85,

    .gyro_offset_x = 1,
    .gyro_offset_y = -2,
    .gyro_offset_z = 0,

    .accel_radius = 1000,
    .mag_radius = 650
};

void startBNO(TwoWire& wire) {

    
    bno = Adafruit_BNO055(55, 0x29, &Wire);

    if (!bno.begin())
    {
        Serial.print("No BNO055 detected");
        while(1);
    }
    else {
        bno.setSensorOffsets(offsets);
    }

    
    delay(1000);

}

float getOrientation_x() {
    bno.getEvent(&orientationEvent, Adafruit_BNO055::VECTOR_EULER);
    return orientationEvent.orientation.x;
}



#endif