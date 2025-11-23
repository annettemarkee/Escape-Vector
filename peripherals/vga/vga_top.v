/*
Top-level module for VGA display
*/
module vga_top (
    // Input: FPGA
    input CLOCK, RESET,
    // TODO: input [3:0] BUTTON,
    // Input: Memory
    // TODO: input [7:0] PIXELDATA,
    // Output: VGA Display
    output HSYNC, VSYNC, VGA_CLK, VGA_BLANK_N, VGA_SYNC_N,
    output [7:0] RED, GREEN, BLUE,
    output vgaAccessingMemory
);
    wire reset_inv = ~RESET;
    wire vgaAccessingMemory;

    // -- -- Clock Adapter
    reg clock_px = 1'b0;
    always @(posedge CLOCK) clock_px <= ~clock_px;

    // -- -- Timing Module
    wire isDrawing;
    wire [10:0] hCount, vCount;

    vga_timing timing (
        .pixelClock(clock_px),
        .reset(reset_inv),
        .HSYNC(HSYNC),
        .VSYNC(VSYNC),
        .isDrawing(isDrawing),
        .hCount(hCount),
        .vCount(vCount)
    );

    // -- -- Driver Module TODO
    /*wire slowPulse;
    wire [9:0] xLocation, yLocation;

    vga_driver driver (
        .pixelClock(clock_px),
        .reset(reset_inv),
        .button(BUTTON),
        .slowPulse(slowPulse),
        .xLocation(xLocation),
        .yLocation(yLocation)
    );*/

    // -- -- Colors Module

    vga_colors colors (
        .pixelClock(clock_px),
        .isDrawing(isDrawing),
        .hCount(hCount),
        .vCount(vCount),
        //.slowPulse(slowPulse), TODO
        //.xLocation(xLocation),
        //.yLocation(yLocation),
        //.pixelData(PIXELDATA),
        .RED(RED),
        .GREEN(GREEN),
        .BLUE(BLUE)
    );

    assign VGA_CLK = clock_px;
    assign VGA_BLANK_N = isDrawing;
    assign VGA_SYNC_N = 1'b0; // composite sync off

endmodule
