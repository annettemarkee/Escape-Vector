/*
Generates color signals (RGB per-pixel)
*/
module vga_colors (
    // Input from FPGA
    input pixelClock,
    // Inputs from vga_timing
    input isDrawing,
    input [9:0] hCount, vCount,
    // Input from vga_driver
    input slowPulse,
    input [9:0] xLocation, yLocation,
    // Input from memory
    input [7:0] pixelData,
    // Output to VGA_DISPLAY
    output reg [7:0] rgb
);

    // Stuff

endmodule
