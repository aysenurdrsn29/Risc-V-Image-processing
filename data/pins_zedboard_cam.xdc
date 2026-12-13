## Pins for top_zedboard_cam (Ibex + camera + VGA) on the ZedBoard.
## Check each pin once against the Digilent ZedBoard master XDC before the first build.
## SW/BTN banks use VADJ (2.5 V by default): if your pins_zedboard.xdc uses another
## IOSTANDARD for switches and buttons, copy it from there.

## 100 MHz clock
set_property -dict { PACKAGE_PIN Y9  IOSTANDARD LVCMOS33 } [get_ports IO_CLK]
create_clock -name sys_clk_pin -period 10.000 [get_ports IO_CLK]

## Button and switches
set_property -dict { PACKAGE_PIN P16 IOSTANDARD LVCMOS25 } [get_ports BTN_C]
set_property -dict { PACKAGE_PIN F22 IOSTANDARD LVCMOS25 } [get_ports {SW[0]}]
set_property -dict { PACKAGE_PIN G22 IOSTANDARD LVCMOS25 } [get_ports {SW[1]}]
set_property -dict { PACKAGE_PIN H22 IOSTANDARD LVCMOS25 } [get_ports {SW[2]}]
set_property -dict { PACKAGE_PIN F21 IOSTANDARD LVCMOS25 } [get_ports {SW[3]}]
set_property -dict { PACKAGE_PIN H19 IOSTANDARD LVCMOS25 } [get_ports {SW[4]}]
set_property -dict { PACKAGE_PIN H18 IOSTANDARD LVCMOS25 } [get_ports {SW[5]}]
set_property -dict { PACKAGE_PIN H17 IOSTANDARD LVCMOS25 } [get_ports {SW[6]}]
set_property -dict { PACKAGE_PIN M15 IOSTANDARD LVCMOS25 } [get_ports {SW[7]}]

## UART to the ESP32 on Pmod JA (same wiring as now: JA1 -> ESP32 GPIO16, JA2 <- ESP32 GPIO17)
set_property -dict { PACKAGE_PIN Y11  IOSTANDARD LVCMOS33 } [get_ports UART_TX]
set_property -dict { PACKAGE_PIN AA11 IOSTANDARD LVCMOS33 } [get_ports UART_RX]

## LEDs
set_property -dict { PACKAGE_PIN T22 IOSTANDARD LVCMOS33 } [get_ports {LED[0]}]
set_property -dict { PACKAGE_PIN T21 IOSTANDARD LVCMOS33 } [get_ports {LED[1]}]
set_property -dict { PACKAGE_PIN U22 IOSTANDARD LVCMOS33 } [get_ports {LED[2]}]
set_property -dict { PACKAGE_PIN U21 IOSTANDARD LVCMOS33 } [get_ports {LED[3]}]
set_property -dict { PACKAGE_PIN V22 IOSTANDARD LVCMOS33 } [get_ports {LED[4]}]
set_property -dict { PACKAGE_PIN W22 IOSTANDARD LVCMOS33 } [get_ports {LED[5]}]
set_property -dict { PACKAGE_PIN U19 IOSTANDARD LVCMOS33 } [get_ports {LED[6]}]
set_property -dict { PACKAGE_PIN U14 IOSTANDARD LVCMOS33 } [get_ports {LED[7]}]

## VGA
set_property -dict { PACKAGE_PIN V20  IOSTANDARD LVCMOS33 } [get_ports {VGA_R[0]}]
set_property -dict { PACKAGE_PIN U20  IOSTANDARD LVCMOS33 } [get_ports {VGA_R[1]}]
set_property -dict { PACKAGE_PIN V19  IOSTANDARD LVCMOS33 } [get_ports {VGA_R[2]}]
set_property -dict { PACKAGE_PIN V18  IOSTANDARD LVCMOS33 } [get_ports {VGA_R[3]}]
set_property -dict { PACKAGE_PIN AB22 IOSTANDARD LVCMOS33 } [get_ports {VGA_G[0]}]
set_property -dict { PACKAGE_PIN AA22 IOSTANDARD LVCMOS33 } [get_ports {VGA_G[1]}]
set_property -dict { PACKAGE_PIN AB21 IOSTANDARD LVCMOS33 } [get_ports {VGA_G[2]}]
set_property -dict { PACKAGE_PIN AA21 IOSTANDARD LVCMOS33 } [get_ports {VGA_G[3]}]
set_property -dict { PACKAGE_PIN Y21  IOSTANDARD LVCMOS33 } [get_ports {VGA_B[0]}]
set_property -dict { PACKAGE_PIN Y20  IOSTANDARD LVCMOS33 } [get_ports {VGA_B[1]}]
set_property -dict { PACKAGE_PIN AB20 IOSTANDARD LVCMOS33 } [get_ports {VGA_B[2]}]
set_property -dict { PACKAGE_PIN AB19 IOSTANDARD LVCMOS33 } [get_ports {VGA_B[3]}]
set_property -dict { PACKAGE_PIN AA19 IOSTANDARD LVCMOS33 } [get_ports VGA_HS]
set_property -dict { PACKAGE_PIN Y19  IOSTANDARD LVCMOS33 } [get_ports VGA_VS]

## Camera data on Pmod JB (JB1-4 = D0-D3, JB7-10 = D4-D7)
set_property -dict { PACKAGE_PIN W12 IOSTANDARD LVCMOS33 } [get_ports {CAM_D[0]}]
set_property -dict { PACKAGE_PIN W11 IOSTANDARD LVCMOS33 } [get_ports {CAM_D[1]}]
set_property -dict { PACKAGE_PIN V10 IOSTANDARD LVCMOS33 } [get_ports {CAM_D[2]}]
set_property -dict { PACKAGE_PIN W8  IOSTANDARD LVCMOS33 } [get_ports {CAM_D[3]}]
set_property -dict { PACKAGE_PIN V12 IOSTANDARD LVCMOS33 } [get_ports {CAM_D[4]}]
set_property -dict { PACKAGE_PIN W10 IOSTANDARD LVCMOS33 } [get_ports {CAM_D[5]}]
set_property -dict { PACKAGE_PIN V9  IOSTANDARD LVCMOS33 } [get_ports {CAM_D[6]}]
set_property -dict { PACKAGE_PIN V8  IOSTANDARD LVCMOS33 } [get_ports {CAM_D[7]}]

## Camera control on Pmod JC
set_property -dict { PACKAGE_PIN AB7 IOSTANDARD LVCMOS33 } [get_ports CAM_PCLK]
set_property -dict { PACKAGE_PIN AB6 IOSTANDARD LVCMOS33 } [get_ports CAM_VSYNC]
set_property -dict { PACKAGE_PIN Y4  IOSTANDARD LVCMOS33 } [get_ports CAM_HREF]
set_property -dict { PACKAGE_PIN AA4 IOSTANDARD LVCMOS33 } [get_ports CAM_RESET]
set_property -dict { PACKAGE_PIN R6  IOSTANDARD LVCMOS33 } [get_ports CAM_SIOC]
set_property -dict { PACKAGE_PIN T6  IOSTANDARD LVCMOS33 PULLUP true } [get_ports CAM_SIOD]
set_property -dict { PACKAGE_PIN T4  IOSTANDARD LVCMOS33 } [get_ports CAM_PWDN]

## PCLK comes in on a normal Pmod pin (not a clock pin)
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets CAM_PCLK_IBUF]
create_clock -name cam_pclk -period 40.000 [get_ports CAM_PCLK]

## The two clocks are unrelated; all crossings go through two flip-flops or a dual-clock BRAM
set_clock_groups -asynchronous -group [get_clocks -include_generated_clocks sys_clk_pin] -group [get_clocks cam_pclk]
