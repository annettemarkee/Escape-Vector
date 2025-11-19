set_global_assignment -entity "vga_pixel_clock_adapter" -library "lib_vga_pixel_clock_adapter" -name IP_TOOL_NAME "altera_pll"
set_global_assignment -entity "vga_pixel_clock_adapter" -library "lib_vga_pixel_clock_adapter" -name IP_TOOL_VERSION "24.1"
set_global_assignment -entity "vga_pixel_clock_adapter" -library "lib_vga_pixel_clock_adapter" -name IP_TOOL_ENV "mwpim"
set_global_assignment -library "lib_vga_pixel_clock_adapter" -name SPD_FILE [file join $::quartus(sip_path) "vga_pixel_clock_adapter.spd"]

set_global_assignment -library "lib_vga_pixel_clock_adapter" -name MISC_FILE [file join $::quartus(sip_path) "vga_pixel_clock_adapter_sim/vga_pixel_clock_adapter.vo"]
