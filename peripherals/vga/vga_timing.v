/*
Generates timing signals (horizontal and vertical sync)
*/
module vga_timing (
    input wire CLOCK, RESET,
    output wire gamma, hSync, vSync,
    output wire [9:0] hCount, vCount
);
    // VGA display beam moves right and down
        // Horizontal sync returns it to the left
        // Vertical sync returns it to the top

    // Beam moves at a fixed rate (monitor refresh rate)
        // Track location by counting clock ticks after hSync and vSync

    // Back porch: after hSync, you must wait x ticks to draw
        // This gives the bar time to return to the left

    // Front porch: after each row, you must wait x ticks
        // This gives bar time to move to next row
            // THEN hSync again

endmodule