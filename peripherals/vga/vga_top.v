/*
    Top-level module for VGA display
*/
module vga_top (
    // Input: FPGA
    input         CLOCK, RESET,
    // Internal Input: ADC
    input         vga_grant,
    // Internal Input: Memory
    input  [15:0] data_out_b,
    // Internal Output: Memory
    output [15:0] addr_b,
    // Internal Output: ADC
    output        vga_req, // 1 if VGA is reading or writing memory
    output        vga_req_done, // 1 after vga_req done, 0 during vga_req
    // External Output: VGA Display
    output        HSYNC, VSYNC, VGA_CLK, VGA_BLANK_N, VGA_SYNC_N,
    output  [7:0] RED, GREEN, BLUE
);
    // -- -- Local Variables
    wire         reset_locked = RESET | ~clock_locked;    // Buttons are passive HI so invert
    wire   [3:0] colorCode;         // indicator for which of 16 colors is used
    wire         isDrawing;         // Draw status, active outside of blanking
    wire  [10:0] hCount, vCount;    // Pixel locations, blanking included
    wire   [3:0] rCount;            // Pixel count in 10px render pixel, 0-9
    wire   [1:0] pCount;            // Pixel count in word, 0-3

    // -- -- Clock Adapter
    // Converts from 50 MHz (FPGA) to 25.175 MHz (VGA 640x480@60)
    wire clock_px, clock_locked;
    clock_vga clock_vga_adapter (
        .refclk(CLOCK),
        .rst(~RESET),
        .outclk_0(clock_px),
        .locked(clock_locked)
    );

    // Output assignments
    assign VGA_CLK = clock_px;
    assign VGA_BLANK_N = isDrawing;
    assign VGA_SYNC_N = 1'b0; // composite sync off

    // -- -- Timing Module
    vga_timing timing (
        .clock_px(clock_px),
        .reset(reset_locked),
        .HSYNC(HSYNC),
        .VSYNC(VSYNC),
        .isDrawing(isDrawing),
        .hCount(hCount),
        .vCount(vCount),
        .rCount(rCount),
        .pCount(pCount),
    );

    // -- -- Memory Access Module
    vga_memaccess memaccess (
        .clock_px(clock_px),
        .reset(reset_locked),
        .isDrawing(isDrawing),
        .hCount(hCount),
        .vCount(vCount),
        .rCount(rCount),
        .pCount(pCount),
        .data_out_b(data_out_b),
        .addr_b(addr_b),
        .pixelToDraw(colorCode),
        .vga_req(vga_req),
        .vga_req_done(vga_req_done),
        .vga_grant(vga_grant)
    );

    // -- -- Colors Module

    vga_colors colors (
        .isDrawing(isDrawing),
        .colorCode(colorCode),
        .RED(RED),
        .GREEN(GREEN),
        .BLUE(BLUE)
    );

endmodule
