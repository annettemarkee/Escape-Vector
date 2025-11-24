/*
    Top-level module for VGA display
*/
module vga_top (
    // Input: FPGA
    input             CLOCK, RESET,
    // TODO: input [3:0] BUTTON,
    // Input: Memory
    // TODO: input [15:0] data_out_b,
    // Output: Memory
    // TODO: output [15:0] addr_b,
    // Internal Output: ADC
    //output wire       vgaUsingMemory,
    // External Output: VGA Display
    output            HSYNC, VSYNC, VGA_CLK, VGA_BLANK_N, VGA_SYNC_N, vgaUsingMemory,
    output      [7:0] RED, GREEN, BLUE
);
    wire reset_inv = ~RESET;
    wire [23:0] pixelData;

    // -- -- Clock Adapter
    reg clock_px = 1'b0;
    always @(posedge CLOCK) clock_px <= ~clock_px;

    // -- -- Timing Module
    wire isDrawing;
    wire [10:0] hCount, vCount;

    vga_timing timing (
        .clock_px(clock_px),
        .reset(reset_inv),
        .HSYNC(HSYNC),
        .VSYNC(VSYNC),
        .isDrawing(isDrawing),
        .hCount(hCount),
        .vCount(vCount)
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
        .clk(clock_px),
        .data_out_a(),
        .data_out_b(data_out_b)
    );

    // -- -- Memory Access Module
    vga_memaccess memaccess (
        .clock_px(clock_px), // Uses actual clock for RAM access, not pixel clock
        .reset(reset_inv),
        .isDrawing(isDrawing),
        .hCount(hCount),
        .vCount(vCount),
        .data_out_b(data_out_b),
        .addr_b(addr_b),
        .pixelData(pixelData),
        .vgaUsingMemory(vgaUsingMemory)
    );

    // -- -- Colors Module

    vga_colors colors (
        .clock_px(clock_px),
        .isDrawing(isDrawing),
        .hCount(hCount),
        .vCount(vCount),
        .pixelData(pixelData),
        .RED(RED),
        .GREEN(GREEN),
        .BLUE(BLUE)
    );

    assign VGA_CLK = clock_px;
    assign VGA_BLANK_N = isDrawing;
    assign VGA_SYNC_N = 1'b0; // composite sync off

endmodule
