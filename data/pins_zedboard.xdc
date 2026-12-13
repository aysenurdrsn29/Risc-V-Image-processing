## ZedBoard pin constraints for the Ibex Demo System
## Based on the Avnet ZedBoard master XDC (Rev C/D)

## Clock source - Bank 13 (100 MHz)
set_property PACKAGE_PIN Y9 [get_ports {IO_CLK}];
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports {IO_CLK}];

## User LEDs - Bank 33
set_property PACKAGE_PIN T22 [get_ports {LED[0]}];
set_property PACKAGE_PIN T21 [get_ports {LED[1]}];
set_property PACKAGE_PIN U22 [get_ports {LED[2]}];
set_property PACKAGE_PIN U21 [get_ports {LED[3]}];
set_property PACKAGE_PIN V22 [get_ports {LED[4]}];
set_property PACKAGE_PIN W22 [get_ports {LED[5]}];
set_property PACKAGE_PIN U19 [get_ports {LED[6]}];
set_property PACKAGE_PIN U14 [get_ports {LED[7]}];

## User DIP switches - Bank 35
set_property PACKAGE_PIN F22 [get_ports {SW[0]}];
set_property PACKAGE_PIN G22 [get_ports {SW[1]}];
set_property PACKAGE_PIN H22 [get_ports {SW[2]}];
set_property PACKAGE_PIN F21 [get_ports {SW[3]}];
set_property PACKAGE_PIN H19 [get_ports {SW[4]}];
set_property PACKAGE_PIN H18 [get_ports {SW[5]}];
set_property PACKAGE_PIN H17 [get_ports {SW[6]}];
set_property PACKAGE_PIN M15 [get_ports {SW[7]}];

## Center push button (reset) - Bank 34
set_property PACKAGE_PIN P16 [get_ports {BTN_C}];

## UART on Pmod JA - Bank 13 (JA1 = TX, JA2 = RX)
set_property PACKAGE_PIN Y11  [get_ports {UART_TX}];
set_property PACKAGE_PIN AA11 [get_ports {UART_RX}];

## IO standards (must come after all PACKAGE_PIN constraints)
## Banks 13 and 33 are fixed at 3.3 V on ZedBoard.
set_property IOSTANDARD LVCMOS33 [get_ports -of_objects [get_iobanks 13]];
set_property IOSTANDARD LVCMOS33 [get_ports -of_objects [get_iobanks 33]];
## Banks 34 and 35 follow the VADJ jumper (J18), set to 2V5 on our board.
set_property IOSTANDARD LVCMOS25 [get_ports -of_objects [get_iobanks 34]];
set_property IOSTANDARD LVCMOS25 [get_ports -of_objects [get_iobanks 35]];