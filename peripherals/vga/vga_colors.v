/*
    Generates color signals (RGB per-pixel)
*/
module vga_colors (
    input  wire        clock_px, isDrawing,
    input  wire [10:0] hCount, vCount,
    input  wire [3:0]  colorCode,
    output reg  [7:0]  RED, GREEN, BLUE
);
    reg [23:0] RGB;

    // Colors
    localparam FULLBLACK    = 4'b0000;
    localparam P1_BASE      = 4'b0001;
    localparam P1_SHADE     = 4'b0010;
    localparam P2_BASE      = 4'b0011;
    localparam P2_SHADE     = 4'b0100;
    localparam SHIP_BASE    = 4'b0101;
    localparam SHIP_SHADE   = 4'b0110;
    localparam ALIEN_BASE   = 4'b0111;
    localparam ALIEN_SHADE  = 4'b1000;
    localparam ALIEN_BLUSH  = 4'b1001;
    localparam HEART_BASE   = 4'b1010;
    localparam HEART_SHADE  = 4'b1011;
    localparam SPACE        = 4'b1100;
    localparam STAR_SHADE   = 4'b1101;
    localparam FULLWHITE    = 4'b1110;
    localparam COLOR16      = 4'b1111;

    reg [7:0] counter;

    always @(posedge clock_px) begin
        if (isDrawing) begin
            RGB     <= colorAdapter(colorCode);
            RED     <= RGB[23:16];
            GREEN   <= RGB[15:8];
            BLUE    <= RGB[7:0];
            /* Screen Test
            RED <= counter;
            GREEN <= 8'h00;
            BLUE <= 8'hFF;
            if (counter > 100) begin
                RED <= 8'h00;
                GREEN <= 8'h00;
                BLUE <= 8'hFF;
            end*/
        end
        else begin
            if (counter < 254) counter <= counter + 1;
            else counter <= 0;
            RED     <= 8'h00;
            GREEN   <= 8'h00;
            BLUE    <= 8'h00;
        end
    end

    /*
        Color adapter
        Converts 4-bit colors to 24-bit output.
    */
    function [23:0] colorAdapter(input reg [3:0] pixel);
        begin
            case (pixel)
                FULLBLACK:      colorAdapter = 24'h000000;
                P1_BASE:        colorAdapter = 24'h16BCD7;
                P1_SHADE:       colorAdapter = 24'h289E9E;
                P2_BASE:        colorAdapter = 24'hED5FB4;
                P2_SHADE:       colorAdapter = 24'hC54B74;
                SHIP_BASE:      colorAdapter = 24'hBCA3AE;
                SHIP_SHADE:     colorAdapter = 24'hAA7F80;
                ALIEN_BASE:     colorAdapter = 24'h8458E2;
                ALIEN_SHADE:    colorAdapter = 24'h2C1882;
                ALIEN_BLUSH:    colorAdapter = 24'hFF97AC;
                HEART_BASE:     colorAdapter = 24'hFF1D21;
                HEART_SHADE:    colorAdapter = 24'h7A0A0C;
                SPACE:          colorAdapter = 24'h0E0E1E;
                STAR_SHADE:     colorAdapter = 24'h363042;
                FULLWHITE:      colorAdapter = 24'hFFFFFF;
                COLOR16:        colorAdapter = 24'h000000;
                default:        colorAdapter = 24'h000000;
            endcase
        end
    endfunction
endmodule
