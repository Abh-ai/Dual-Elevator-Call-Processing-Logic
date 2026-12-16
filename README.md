# FPGA elevator controller

What happens when someone presses **1** and **3** at the same time? Starting at ground level, the single car goes to 3 first, then returns to 1. The dual-car controller sends one car to each floor.

This project explores two ways to serve four stops (G, 1, 2 and 3) using Verilog, Simulink and a Digilent Cmod S6 board with a Spartan-6 FPGA.

[Single-car FSM](rtl/atry.v) · [Dual-car dispatcher](rtl/d2.v) · [Simulink model](model/elevator.slx) · [Testbench](sim/tb.v) · [Simulation log](sim/results.txt)

## Two calls, two dispatch strategies

![Floor positions over 32 simulated cycles for the single car and both cars in the dual design](images/dispatch.svg)

The testbench applies the same two calls to both designs. The traces are slightly offset where cars share a floor. Cycle numbers use shortened simulation counters.

| Cycle | Single car | Dual cars |
| ---: | --- | --- |
| 2 | Both calls register | Both calls register |
| 10 | Moving toward 3 | Car 1 stops at 1 while car 2 continues upward |
| 17 | Reaches 3 | Car 2 is on floor 2 |
| 24 | Still on 3 | Both calls have cleared |
| 32 | Returns to 1 | Cars remain at 1 and 3 |

## Control logic

**Single car** — A priority encoder selects the highest pending floor. A four-state finite state machine controls movement and door timing using IDLE, GO_UP, GO_DW and STOP.

**Dual cars** — The dispatcher compares each car's distance from the requested floor. If the distances match, car 1 takes G or 1 and car 2 takes 2 or 3. Each car tracks its own requests and keeps moving in its current direction while requests remain ahead. A call clears when its door timer expires.

## Hardware prototypes

| Single car | Dual cars |
| --- | --- |
| <img src="images/single.jpg" height="330" alt="Single-car Cmod S6 breadboard with motor and LEDs"> | <img src="images/dual.jpg" height="330" alt="Dual-car prototype with push buttons and two sets of LEDs"> |

The breadboards use push buttons for calls and LEDs for floor indication. Reset and call buttons are active low. Floor position uses one-hot encoding, from 0001 at ground level to 1000 on floor 3.

The [Simulink model](model/elevator.slx) shows the digital logic design. The hardware prototypes used Xilinx ISE. Board-specific pin constraints and a programming bitstream are not included.

## Run the Verilog tests

With Icarus Verilog installed, run these commands from the repository root.

~~~sh
iverilog -g2005 -s tb -o elevator.vvp rtl/atry.v rtl/d2.v sim/tb.v
vvp elevator.vvp
~~~

**11 checks passed** in Icarus Verilog using the WebAssembly build. The [test log](sim/results.txt) covers reset, priority, simultaneous calls, tie-breaking, nearest-car selection, door timing and direction reversal.

The testbench overrides the movement and door counters with 5 and 4 ticks. Both designs default to 8,000,000 and 16,000,000 ticks. The single-car source exposes these as parameters for testing.

These tests cover selected input sequences. The single-car FSM does not reconsider direction during descent if a new higher-priority call appears above it. Button debouncing, board timing and physical door interlocks are outside this simulation. This is a lab demonstrator.
