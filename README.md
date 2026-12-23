# FPGA 3-Digit PIN Lock (Basys 3)

A 3-digit PIN lock written in Verilog for the Basys 3 board (Artix-7 XC7A35T).

## Hardware output
Photos of the original build (not of the rebuilt files), showing the display bug.

Correct PIN (intended: PASS)

![Correct PIN](board-correct.png)

Wrong PIN (intended: FAIL)

![Wrong PIN](board-wrong.png)

## Features
- PIN entry on slide switches SW[11:0], 4 bits per digit
- BTNC submits, BTNR resets
- Moore FSM: IDLE, PASS, FAIL, LOCK
- Locks after three wrong attempts until reset
- Button synchroniser and debounce
- Multiplexed 7-segment display

## Use
1. Create a Vivado project for `xc7a35tcpg236-1`.
2. Add `pin_lock.v`, `debounce.v` and `pin_lock.xdc`.
3. Generate the bitstream and program the board.
4. Press BTNR, set the switches, then press BTNC.

The default PIN is 7-3-5. Change it with the `SECRET_D2`, `SECRET_D1` and `SECRET_D0` parameters.

## Known issues (not yet fixed)
The 7-segment text does not display correctly on the board.
- Character codes 16 to 18 (O, P, S) do not fit in 4 bits. These need to be 5 bits wide.
- Segment patterns are written in a-to-g order, but the constraints map `seg[0]` to segment a, so the bits need reversing.

## Note on the source
The original project files were lost. `pin_lock.v` and `pin_lock.xdc` were rebuilt from the project report, and `debounce.v` was newly written with Claude. These rebuilt files have not been tested on hardware.
