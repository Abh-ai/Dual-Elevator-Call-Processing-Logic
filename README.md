# FPGA elevator controller

What happens when someone presses **1** and **3** at the same time? Starting at ground level, the single car goes to 3 first, then returns to 1. The dual-car controller sends one car to each floor.

This project explores two ways to serve four stops (G, 1, 2 and 3) using Verilog, Simulink and a Digilent Cmod S6 board with a Spartan-6 FPGA.

**[Watch the hardware demo on Google Drive](https://drive.google.com/file/d/1kx_GYR_lJCHJb6inVCpjLbHQvw4yqPrI/view)**

[Single-car Verilog](rtl/atry.v) · [Dual-car Verilog](rtl/d2.v) · [Simulink model](model/elevator.slx)

## Hardware prototypes

| Single car | Dual cars |
| --- | --- |
| <img src="images/single.jpg" height="330" alt="Single-car Cmod S6 breadboard with motor and LEDs"> | <img src="images/dual.jpg" height="330" alt="Dual-car prototype with push buttons and two sets of LEDs"> |

The breadboards use push buttons for calls and LEDs for floor indication. Reset and call buttons are active low. Floor position uses one-hot encoding, from 0001 at ground level to 1000 on floor 3.

## Control logic

**Single car** — A priority encoder selects the highest pending floor. A four-state finite state machine controls movement and door timing using IDLE, GO_UP, GO_DW and STOP.

**Dual cars** — The dispatcher compares each car's distance from the requested floor. If the distances match, car 1 takes G or 1 and car 2 takes 2 or 3. Each car tracks its own requests and keeps moving in its current direction while requests remain ahead. A call clears when its door timer expires.

## Simulink model

[![Overview of the elevator control logic in Simulink](images/simulink-overview.png)](images/simulink-overview.png)

[View the full-size diagram](images/simulink-overview.png) · [Open the Simulink model](model/elevator.slx)

### Floor response

![Floor requests and the simulated floor position](images/floor-response.png)

The orange trace shows the car moving from ground level through floors 1, 2 and 3. The narrow pulses mark floor requests in the model.

## Xilinx ISE

The hardware prototypes used Xilinx ISE. Select **atry** for the single-car design or **d2** for the dual-car design.

### Pin constraints

[Single car · atry.ucf](constraints/atry.ucf) · [Dual car · d2.ucf](constraints/d2.ucf)

Both files are **partial templates**. The Cmod S6 Rev A.0 schematic (sheet 3, IC5D) maps FPGA-GCLK to N8. The [Digilent manual, section 4](https://digilent.com/reference/_media/reference/programmable-logic/cmod-s6/cmods6_rm.pdf#page=3) specifies 8 MHz, giving a period of 125 ns.

Only the clock is constrained. All other pins are commented placeholders. Match the template to the selected top module and verify the actual breadboard connections and I/O standards before programming. The button inputs and reset are active low. The board's two onboard buttons alone cannot supply all four floor requests.

### Optional simulation in ISim

The [Verilog test fixture](sim/elevator_tb.v) exercises both controllers together. It starts with requests for floors 1 and 3, then tests a return to ground, a request for floor 2 and a reset.

1. Add both Verilog files from the **rtl** folder to your ISE project.
2. Add **sim/elevator_tb.v** as a simulation source. Select **Simulation** and **Behavioral** in the hierarchy.
3. Select **elevator_tb** as the simulation top and run **Simulate Behavioral Model** under ISim.
4. Run for 1 µs or until the fixture finishes at 700 ns. Compare **solo**, **car1** and **car2**. Watch **pending** to see when calls clear.

The fixture uses a 10 ns clock and shortens the movement and door counters to 5 and 4 ticks. These settings apply only during simulation. The controller defaults remain 8,000,000 and 16,000,000 ticks.

This lab prototype uses simplified control logic. During descent, the single-car controller does not reconsider its direction if a new higher-priority request arrives above it.
