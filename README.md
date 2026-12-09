<div align="center">

# ✈️ FPGA Flight Stick

### Motion-Controlled Interface for FlightGear

Tilt a **Digilent Nexys A7** FPGA board to fly a plane in the **FlightGear** flight simulator.

![Verilog](https://img.shields.io/badge/HDL-Verilog-blue)
![Board](https://img.shields.io/badge/Board-Nexys%20A7--100T-orange)
![FPGA](https://img.shields.io/badge/FPGA-Artix--7-red)
![Tool](https://img.shields.io/badge/Tool-Vivado-green)
![Sim](https://img.shields.io/badge/Simulator-FlightGear-lightgrey)

University of Ruhuna · Faculty of Engineering · Department of Electrical and Information Engineering

</div>

---

## 📑 Contents

- [How it works](#-how-it-works)
- [Controls](#-controls)
- [The data line](#-the-data-line)
- [Modules](#-modules)
- [Folder layout](#-folder-layout)
- [Build and program](#-build-and-program)
- [Fly in FlightGear](#-fly-in-flightgear)
- [Troubleshooting](#-troubleshooting)
- [Team](#-team)

## 🧭 How it works

```mermaid
flowchart LR
    A[ADXL362<br/>accelerometer] -- SPI 1 MHz --> B[spi_master.v]
    B --> C[adxl362_ctrl.v<br/>X and Y every 10 ms]
    C --> D[top.v<br/>limit + dead zone]
    E[BTNU / BTND] --> F[top.v<br/>throttle 0-100]
    G[SW0 / SW1] --> H[top.v<br/>flaps / gear]
    F --> L[16 LEDs<br/>throttle bar]
    D --> M[top.v<br/>build text line]
    F --> M
    H --> M
    M --> U[uart_tx.v<br/>115200 baud]
    U -- USB cable --> P[PC: FlightGear<br/>fpga_controls.xml]
```

No extra hardware is needed. Everything uses parts already on the Nexys A7 board.

## 🎮 Controls

| Board input | Flight control | Range |
| --- | --- | --- |
| Tilt left / right | Aileron (roll) | −32 to +32 (about 30° = full stick) |
| Tilt forward / back | Elevator (pitch) | −32 to +32 |
| Hold **BTNU** / **BTND** | Throttle up / down | 0 to 100, shown on the 16 LEDs |
| **SW0** | Flaps | 0 = up, 1 = down |
| **SW1** | Landing gear | 0 = up, 1 = down |
| **CPU RESET** | Throttle back to 0 | |

> [!TIP]
> Small tilts between −4 and +4 are ignored (dead zone), so the plane stays steady while you hold the board level.

## 📨 The data line

Thirty times a second the board sends one line of text to the PC:

```text
+012,-005,+080,1,1
```

| Field | Example | Meaning |
| --- | --- | --- |
| 1 | `+012` | Aileron |
| 2 | `-005` | Elevator |
| 3 | `+080` | Throttle |
| 4 | `1` | Flaps |
| 5 | `1` | Landing gear |

<details>
<summary><b>Why these numbers? (click to open)</b></summary>

- A line is 19 characters. At 10 bits per character that is 190 bits, about **1.65 ms** at 115200 baud.
- 30 lines a second uses only about **5%** of the serial link.
- 100,000,000 ÷ 115,200 ≈ **868** clock cycles per UART bit.
- 100 MHz ÷ (2 × 50) = **1 MHz** SPI clock.
- The sensor is read every **10 ms** (1,000,000 clock cycles).

</details>

## 🧩 Modules

<details>
<summary><b>top.v</b> · ties everything together</summary>

- Limits the tilt to ±32 and ignores values between −4 and +4.
- Synchronises the buttons and changes the throttle by 1 every 20 ms while a button is held.
- Shows the throttle as a bar on the 16 LEDs.
- Turns the values into ASCII text and sends one line every 1/30 s through the UART.

</details>

<details>
<summary><b>spi_master.v</b> · talks SPI to the sensor</summary>

- SPI mode 0: the clock rests low, data is read on the rising edge, most significant bit first.
- Pulls chip select low, exchanges 24 or 32 bits, raises chip select and pulses `done`.

</details>

<details>
<summary><b>adxl362_ctrl.v</b> · runs the ADXL362</summary>

1. Waits 10 ms after power-up.
2. Writes `0x02` to register `0x2D` (POWER_CTL) to start measuring.
3. Every 10 ms reads `XDATA` (0x08) and `YDATA` (0x09).

</details>

<details>
<summary><b>uart_tx.v</b> · sends bytes to the PC</summary>

- One start bit (0), 8 data bits with the lowest bit first, one stop bit (1).
- 868 clock cycles per bit for 115200 baud.

</details>

<details>
<summary><b>nexys_a7.xdc</b> and <b>fpga_controls.xml</b></summary>

- `nexys_a7.xdc` maps every port to its FPGA pin, sets 3.3 V I/O, the 100 MHz clock and the QSPI flash settings.
- `fpga_controls.xml` tells FlightGear how to read the line and scales each value (for example ±32 → ±1.0).

</details>

## 📁 Folder layout

```text
fpga-flight-stick/
├── src/
│   ├── top.v
│   ├── spi_master.v
│   ├── adxl362_ctrl.v
│   └── uart_tx.v
├── constr/
│   └── nexys_a7.xdc
├── flightgear/
│   └── fpga_controls.xml
└── scripts/
    └── create_project.tcl
```

## 🛠️ Build and program

1. Open Vivado, go to the **Tcl Console** and run:

   ```tcl
   cd <path-to>/fpga-flight-stick
   source scripts/create_project.tcl
   ```

2. Click **Generate Bitstream**.
3. Open **Hardware Manager** → **Open Target** → **Auto Connect** → **Program Device**.

<details>
<summary><b>Keep the design after power-off (QSPI flash)</b></summary>

1. In **Settings → Bitstream**, tick `-bin_file` and generate the bitstream again.
2. In Hardware Manager, right-click the FPGA → **Add Configuration Memory Device** → `s25fl128sxxxxxx0-spi-x1_x2_x4`.
3. Program it with the `.bin` file from `vivado/flight_stick.runs/impl_1/`.
4. Move jumper **JP1** to **QSPI** and power-cycle the board.

</details>

## 🛫 Fly in FlightGear

1. Copy `flightgear/fpga_controls.xml` into FlightGear's `data/Protocol` folder.
2. Find the board's COM port in **Device Manager → Ports (COM & LPT)**.
3. In the FlightGear launcher, open **Settings → Additional Settings** and add:

   ```text
   --generic=serial,in,50,COM5,115200,fpga_controls
   ```

   Replace `COM5` with your COM port.
4. Choose the **Cessna 172** and click **Fly!**

> [!NOTE]
> To test without FlightGear, open PuTTY on the same COM port at 115200 baud. You should see about 30 lines a second. Close PuTTY before starting FlightGear.

## 🔧 Troubleshooting

<details>
<summary>A control works backwards</summary>

Change the sign of that control's `<factor>` in `fpga_controls.xml`, for example `0.03125` → `-0.03125`. No need to rebuild in Vivado.

</details>

<details>
<summary>Nothing appears on the COM port</summary>

- Check that the board is programmed (the DONE LED is on).
- Use the higher COM number if two appear.
- Make sure no other program has the port open.

</details>

<details>
<summary>The plane drifts while the board is flat</summary>

The table may be slightly tilted. Widen the dead zone in the `shape` function in `top.v` (change the `4`s to `6`).

</details>

## 👥 Team

| Name | Registration No. | Part |
| --- | --- | --- |
| Koswattage K.S.T. | EG/2023/5687 | Top module, message builder, integration |
| Nelundeniya N.Y.M. | EG/2023/5748 | SPI master |
| Walakanda W.K.C.D. | EG/2023/5939 | ADXL362 controller |
| Sharinda W.G.I. | EG/2023/5889 | UART, pin constraints, FlightGear protocol |
