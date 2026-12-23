#include <SPI.h>
const int cs =10;
void writeRegister(uint8_t reg,uint8_t value) {
  // put your setup code here, to run once:
  digitalWrite(cs,LOW);//start spi transaction
  SPI.transfer(reg);//memory address of register
  SPI.transfer(value);//value to send on register
  digitalWrite(cs,HIGH);//end spi transaction

}

uint8_t readRegister(uint8_t reg){
  digitalWrite(cs,LOW);
  SPI.transfer(0x80|reg);//bit 7=1 for read
  uint8_t val = SPI.transfer(0x00);//sends dummy byte 0x00 to generate 8 clock pulses on sck because ADXL345 cannot generate pulses on its own
  // while ADXL345 shifts the registers contents back to arduino on MISO line and get saved into val
  digitalWrite(cs,HIGH);
  return val;  
}



void setup() {
  
  Serial.begin(115200);//start serial communication at 
  pinMode(cs,OUTPUT);
  digitalWrite(cs,HIGH);//idle condition so ADXL345 doesnot mistaking electrical noise
  SPI.begin();//initializes arduino SPI hardware peripheral (sck,mosi,miso)
  SPI.beginTransaction((SPISettings(1000000,MSBFIRST,SPI_MODE3)));

  uint8_t devID=readRegister(0x00);
  Serial.print("Device ID: 0x");
  Serial.println(devID, HEX);
  
  writeRegister(0x31,0x01);//DATA_FORMAT: 4-wire SPI,+/-4g
  writeRegister(0x2C,0x0A);//BW_RATE: 100Hz reads data 100 times a second
  writeRegister(0x2D,0x08);//POWER_CTL the ADXL345 powers up in standby mode to ssave power 

}


void loop() {
  digitalWrite(cs,LOW);
  SPI.transfer(0x80 | 0x40 | 0x32);
  int16_t rawX = SPI.transfer(0x00) | (SPI.transfer(0x00) << 8);
  int16_t rawY = SPI.transfer(0x00) | (SPI.transfer(0x00) << 8);
  int16_t rawZ = SPI.transfer(0x00) | (SPI.transfer(0x00) << 8);

  digitalWrite(cs, HIGH);
  float ax = rawX / 128.0f;
  float ay = rawY / 128.0f;
  float az = rawZ / 128.0f;
  //calculate tilt angles
  float roll  = atan2(ay, az) * 180.0f / M_PI;
  float pitch = atan2(-ax, sqrtf(ay * ay + az * az)) * 180.0f / M_PI;

  // Stream CSV format expected by the Processing 3D sketch
  Serial.print(roll, 2);
  Serial.print(",");
  Serial.println(pitch, 2);
  delay(30);

  

}

