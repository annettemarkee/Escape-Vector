/*
Generates color signals (RGB per-pixel)
*/
module vga_colors (
    input  wire        pixelClock,
    input  wire        isDrawing,
    input  wire [10:0] hCount,
    input  wire [10:0] vCount,
    output reg  [7:0]  RED,
    output reg  [7:0]  GREEN,
    output reg  [7:0]  BLUE
);

    always @(posedge pixelClock) begin
        RED   <= 8'hFF;
        GREEN <= 8'h00;
        BLUE  <= 8'h00;
    end

endmodule

/*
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
    /*
    output reg [7:0] RED, GREEN, BLUE // TODO: these don't have to be regs if we assign colors outside always
);
    // TODO: remove this temp 8-bit color register
    reg [2:0] rgb;

    always @* begin
        if (isDrawing) begin
            // Use hCount and vCount to pick current location
            // Draw what should be there

            // For now, super simple module. Just draw red at a given spot.
            if (hCount > 600 && vCount > 500) begin
                // Convert 7:0 pixel data to 24-bit
                rgb <= 3'b111;
            end
            else rgb <= 3'b000;
        end
        else rgb <= 3'b000; // No RGB when not drawing

        // TODO: adapt this temp color converter to a proper module
        if (rgb <= 3'b111) begin
            RED <= 8'b11111111;
            GREEN <= 8'b00000000;
            BLUE <= 8'b00000000;
        end else begin
            RED <= 8'b00000000;
            GREEN <= 8'b00000000;
            BLUE <= 8'b00000000;
        end
    end

    /*
    always @(posedge pixelClock) begin
        if (isDrawing) begin
            // Use hCount and vCount to pick current location
            // Draw what should be there

            // For now, super simple module. Just draw red at a given spot.
            if (hCount < 400 || vCount < 400 || hCount > 1400 || vCount > 600) begin
                // Convert 7:0 pixel data to 24-bit
                rgb <= 8'b00000000;
            end else begin
                rgb <= 8'b11111111;
            end
        end
        else rgb <= 8'b00000000; // No RGB when not drawing

        // TODO: adapt this temp color converter to a proper module
        if (rgb <= 8'b11111111) begin
            RED <= 8'b11111111;
            GREEN <= 8'b00000000;
            BLUE <= 8'b00000000;
        end else begin
            RED <= 8'b00000000;
            GREEN <= 8'b00000000;
            BLUE <= 8'b00000000;
        end
    end
endmodule
*/