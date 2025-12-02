set_global_assignment -entity "clock_vga" -library "lib_clock_vga" -name IP_TOOL_NAME "altera_pll"
set_global_assignment -entity "clock_vga" -library "lib_clock_vga" -name IP_TOOL_VERSION "25.1"
set_global_assignment -entity "clock_vga" -library "lib_clock_vga" -name IP_TOOL_ENV "mwpim"
set_global_assignment -library "lib_clock_vga" -name SPD_FILE [file join $::quartus(sip_path) "clock_vga.spd"]

set_global_assignment -library "lib_clock_vga" -name MISC_FILE [file join $::quartus(sip_path) "clock_vga_sim/clock_vga.vo"]
