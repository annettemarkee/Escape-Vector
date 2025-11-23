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
    // TODO: Draw pixels at locations
    // TODO: implement 64x48 scaling
    always @(posedge pixelClock) begin
        if (isDrawing) begin
            RED   <= 8'hFF;
            GREEN <= 8'h00;
            BLUE  <= 8'h00;
        end
        else begin
            RED     <= 8'h00;
            GREEN   <= 8'h00;
            BLUE    <= 8'h00;
        end
    end
endmodule
