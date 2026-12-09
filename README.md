# FPGA Flight Stick: Motion-Controlled Interface for FlightGear

Verilog project for the Digilent Nexys A7-100T (Artix-7). Tilt the board to fly a plane in the FlightGear flight simulator.

University of Ruhuna, Faculty of Engineering, Department of Electrical and Information Engineering.

## Team

| Name | Registration No. |
| --- | --- |
| Walakanda W.K.C.D. | EG/2023/5939 |
| Sharinda W.G.I. | EG/2023/5889 |
| Nelundeniya N.Y.M. | EG/2023/5748 |
| Koswattage K.S.T. | EG/2023/5687 |

## Controls

| Board input | Flight control |
| --- | --- |
| Tilt left / right | Aileron (roll) |
| Tilt forward / back | Elevator (pitch) |
| BTNU / BTND | Throttle up / down (0 to 100, shown on the 16 LEDs) |
| SW0 | Flaps (0 = up, 1 = down) |
| SW1 | Landing gear (0 = up, 1 = down) |
| CPU RESET | Throttle back to 0 |

## How it works

1. `spi_master.v` talks SPI (mode 0, 1 MHz) to the on-board ADXL362 accelerometer.
2. `adxl362_ctrl.v` switches the ADXL362 on and reads the X and Y tilt every 10 ms.
3. `top.v` limits the tilt, adds a dead zone, runs the throttle and builds a text line.
4. `uart_tx.v` sends that line to the PC 30 times a second at 115200 baud, for example `+012,-005,+080,1,1`.
5. FlightGear reads the line with the generic protocol file `flightgear/fpga_controls.xml`.

## Folder layout

```
src/          Verilog source files
constr/       Pin constraints for the Nexys A7-100T
flightgear/   FlightGear generic protocol file
scripts/      Vivado project script
```

## Build

1. Open the Vivado Tcl console in this folder and run `source scripts/create_project.tcl`.
2. Click **Generate Bitstream**, then program the board from the Hardware Manager.
3. To keep the design after power-off, write the `.bin` file to the QSPI flash (`s25fl128sxxxxxx0-spi-x1_x2_x4`) and set jumper JP1 to QSPI.

## Fly

1. Copy `flightgear/fpga_controls.xml` into FlightGear's `data/Protocol` folder.
2. Find the board's COM port in Device Manager (Ports (COM & LPT)).
3. In the FlightGear launcher, add this line under **Settings > Additional Settings** (use your COM port):

```
--generic=serial,in,50,COM5,115200,fpga_controls
```

4. Pick the Cessna 172 and click **Fly!**

To test without FlightGear, open PuTTY on the same COM port at 115200 baud. You should see one line about 30 times a second.
