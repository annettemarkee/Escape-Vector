/*
    Top-level module for VGA display
*/
module vga_top (
    // Input: FPGA
    input        CLOCK, RESET,
    /* TODO: connect memory from main system, rather than internal
    // Input: Memory
    input  [15:0] data_out_b,
    // Output: Memory
    output [15:0] addr_b,
    output [15:0] data_in_b;
    output        vga_write, // 1 if VGA is writing memory
    */
    // Internal Output: ADC
    output       vga_req, // 1 if VGA is reading or writing memory
    // External Output: VGA Display
    output       HSYNC, VSYNC, VGA_CLK, VGA_BLANK_N, VGA_SYNC_N,
    output [7:0] RED, GREEN, BLUE
);
    // -- -- Local Variables
    wire         reset_inv = ~RESET | ~clock_locked;    // Buttons are passive HI so invert
    wire   [3:0] colorCode;         // indicator for which of 16 colors is used
    wire         isDrawing;         // Draw status, active outside of blanking
    wire  [10:0] hCount, vCount;    // Pixel locations, blanking included
    wire   [3:0] rCount;            // Pixel count in 10px render pixel, 0-9
    wire   [1:0] pCount;            // Pixel count in word, 0-3
    wire  [11:0] wordAddr;

    // -- -- Clock Adapter
    // Converts from 50 MHz (FPGA) to 25.175 MHz (VGA 640x480@60)
    reg clock_px, clock_locked;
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
        .reset(reset_inv),
        .HSYNC(HSYNC),
        .VSYNC(VSYNC),
        .isDrawing(isDrawing),
        .hCount(hCount),
        .vCount(vCount),
        .rCount(rCount),
        .pCount(pCount),
        .wordAddr(wordAddr)
    );

    // TODO: Delete dual port ram and socket this into main project
    wire [15:0] addr_b;
    wire [15:0] data_out_b;
    dual_port_ram memory (
        .data_in_a (16'h0000),
        .data_in_b (16'h0000),
        .addr_a    (16'h0000),
        .addr_b    (addr_b),
        .we_a      (1'b0),
        .we_b      (1'b0),
        .clk(CLOCK),
        .data_out_a(),
        .data_out_b(data_out_b)
    );

    // -- -- Memory Access Module
    vga_memaccess memaccess (
        .clock_px(clock_px),
        .reset(reset_inv),
        .isDrawing(isDrawing),
        .hCount(hCount),
        .vCount(vCount),
        .rCount(rCount),
        .pCount(pCount),
        .wordAddr(wordAddr),
        .data_out_b(data_out_b),
        .addr_b(addr_b),
        .pixelToDraw(colorCode),
        .vga_req(vga_req)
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
