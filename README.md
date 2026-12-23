# ADXL345 3D Tilt Angle Measurement (4-Wire SPI + Processing)

A real-time roll and pitch tilt measurement system built with an **Arduino** and an **ADXL345 3-axis accelerometer** over register-level **4-wire SPI**, visualized in real time with a **Processing (Java)** 3D dashboard.

![3D Tilt Demo](docs/demo.gif)

## Technical Overview
* **Register-Level 4-Wire SPI:** Uses `SPI.h` at `1 MHz` (`SPI_MODE3`, `MSBFIRST`) to verify `DEVID` (`0x00`) and configure the sensor directly:
  * `0x31` (`DATA_FORMAT` = `0x01`): 4-wire SPI, ± 4g range (`128.0 LSB/g`).
  * `0x2C` (`BW_RATE` = `0x0A`): 100 Hz output data rate.
  * `0x2D` (`POWER_CTL` = `0x08`): Measurement mode enabled.
* **Multi-Byte Burst Read (`0x80 | 0x40 | 0x32`):** Reads all 6 axis data bytes (`DATAX0`–`DATAZ1`) in a single chip-select transaction.
* **Tilt Angle Math:**
  \[\text{Roll} = \operatorname{atan2}(a_y, a_z) \times \frac{180}{\pi}, \quad \text{Pitch} = \operatorname{atan2}\left(-a_x, \sqrt{a_y^2 + a_z^2}\right) \times \frac{180}{\pi}\]

## Hardware Wiring (Arduino Uno / Nano)
| ADXL345 Pin | Arduino Pin | Function |
| :--- | :--- | :--- |
| **VCC** | `3.3V` | Power Supply |
| **GND** | `GND` | Ground |
| **CS** | `D10` | Chip Select (`cs`) |
| **SCL** | `D13` | SPI Clock (`SCK`) |
| **SDA** | `D11` | Master Out Slave In (`MOSI`) |
| **SDO** | `D12` | Master In Slave Out (`MISO`) |

## Project Structure
```text
├── arduino/
│   └── tilt_sensor_spi/
│       └── tilt_sensor_spi.ino
├── processing/
│   └── tilt_visualizer_3d/
│       └── tilt_visualizer_3d.pde
└── docs/
    └── demo.gif
