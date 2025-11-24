/*
    Generates color signals (RGB per-pixel)
*/
module vga_colors (
    input  wire        clock_px, isDrawing,
    input  wire [10:0] hCount, vCount,
    input  wire [23:0] pixelData,
    output reg  [7:0]  RED, GREEN, BLUE
);
    // TODO: Draw pixels at locations
    // TODO: implement 64x48 scaling
    always @(posedge clock_px) begin
        if (isDrawing) begin
            RED     <= pixelData[23:16];
            GREEN   <= pixelData[15:8];
            BLUE    <= pixelData[7:0];
        end
        else begin
            RED     <= 8'h00;
            GREEN   <= 8'h00;
            BLUE    <= 8'h00;
        end
    end
endmodule
