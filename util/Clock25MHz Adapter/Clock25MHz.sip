set_global_assignment -entity "Clock25MHz" -library "lib_Clock25MHz" -name IP_TOOL_NAME "altera_pll"
set_global_assignment -entity "Clock25MHz" -library "lib_Clock25MHz" -name IP_TOOL_VERSION "24.1"
set_global_assignment -entity "Clock25MHz" -library "lib_Clock25MHz" -name IP_TOOL_ENV "mwpim"
set_global_assignment -library "lib_Clock25MHz" -name SPD_FILE [file join $::quartus(sip_path) "Clock25MHz.spd"]

set_global_assignment -library "lib_Clock25MHz" -name MISC_FILE [file join $::quartus(sip_path) "Clock25MHz_sim/Clock25MHz.vo"]
