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
    output HSYNC, VSYNC, pll_lock, // temp
    output [7:0] RED, GREEN, BLUE
);

    // -- -- Clock Adapter
    // 50MHz board-clock adapted to 148.50MHz pixel-clock
    wire clock_px;
    // PLL lock status: HI when clock is stable
    //wire pll_lock;

    vga_pixel_clock_adapter pixel_clock_adapter (
        .refclk(CLOCK),
        .rst(RESET),
        .outclk_0(clock_px),
        .locked(pll_lock)
    );

    // PLL lock keeps reset active until clock is stable
    wire reset_px = RESET | ~pll_lock;

    // -- -- Timing Module
    wire isDrawing;
    wire [10:0] hCount, vCount;

    vga_timing timing (
        .pixelClock(clock_px),
        .reset(reset_px),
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
        .reset(reset_px),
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

endmodule
