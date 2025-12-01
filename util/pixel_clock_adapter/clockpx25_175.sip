set_global_assignment -entity "clockpx25_175" -library "lib_clockpx25_175" -name IP_TOOL_NAME "altera_pll"
set_global_assignment -entity "clockpx25_175" -library "lib_clockpx25_175" -name IP_TOOL_VERSION "24.1"
set_global_assignment -entity "clockpx25_175" -library "lib_clockpx25_175" -name IP_TOOL_ENV "mwpim"
set_global_assignment -library "lib_clockpx25_175" -name SPD_FILE [file join $::quartus(sip_path) "clockpx25_175.spd"]

set_global_assignment -library "lib_clockpx25_175" -name MISC_FILE [file join $::quartus(sip_path) "clockpx25_175_sim/clockpx25_175.vo"]
