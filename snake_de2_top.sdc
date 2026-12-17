# 1. Hlavni 50 MHz hodiny z oscilatoru na desce DE2 (PIN_N2)
create_clock -name CLK -period 20.000 [get_ports {CLK}]

# 2. Odvozene 25 MHz hodiny (pixel_clk) generovane v modulu vga_sync
create_generated_clock -name pixel_clk -source [get_ports {CLK}] -divide_by 2 [get_registers {vga_sync:VGA_SYNC|pixel_clk}]

# 3. Automaticky vypocet nejistot hodin
derive_clock_uncertainty

# 4. Ignorovani casovani na pomalych vstupech (tlacitka/switche/reset) a VGA vystupech
set_false_path -from [get_ports {RESET BTN_UP BTN_DOWN BTN_LEFT BTN_RIGHT}]
set_false_path -to [get_ports {VGA_CLK VGA_HS VGA_VS VGA_BLANK_N VGA_SYNC_N VGA_R* VGA_G* VGA_B*}]