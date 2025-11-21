/*
Generates color signals (RGB per-pixel)
*/
module vga_colors (
    // Input from FPGA
    input pixelClock,
    // Inputs from vga_timing
    input isDrawing,
    input [10:0] hCount, vCount,
    // Input from vga_driver
    /*TODO
    input slowPulse,
    input [9:0] xLocation, yLocation,
    // Input from memory
    input [7:0] pixelData,
    */
    // Output to VGA_DISPLAY
    output reg [7:0] rgb
);

    always @(posedge pixelClock) begin
        if (isDrawing) begin
            // Use hCount and vCount to pick current location
            // Draw what should be there

            // For now, super simple module. Just draw red at a given spot.
            if (hCount < 100 || vCount < 100 || hCount > 1820 || vCount > 980) begin
                rgb <= 8'b00000000;
            end else begin
                rgb <= 8'b11111111;
            end
        end
        else rgb <= 8'b00000000; // No RGB when not drawing
    end

endmodule
