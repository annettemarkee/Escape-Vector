/*
    Generates color signals (RGB per-pixel)
*/
module vga_colors (
    input  wire        isDrawing,
    input  wire [3:0]  colorCode,
    output reg  [7:0]  RED, GREEN, BLUE
);
    reg [23:0] RGB;

    // Colors
    localparam FULLBLACK            = 4'b0000;
    localparam P1_BASE              = 4'b0001;
    localparam P1_SHADE             = 4'b0010;
    localparam P2_BASE              = 4'b0011;
    localparam P2_SHADE             = 4'b0100;
    localparam SHIP_BASE            = 4'b0101;
    localparam SHIP_SHADE           = 4'b0110;
    localparam EXPLOSION_BRIGHT     = 4'b0111;
    localparam EXPLOSION_MID        = 4'b1000;
    localparam EXPLOSION_DIM        = 4'b1001;
    localparam P1_DAMAGED           = 4'b1010;
    localparam P2_DAMAGED           = 4'b1011;
    localparam SPACE                = 4'b1100;
    localparam STAR_SHADE           = 4'b1101;
    localparam FULLWHITE            = 4'b1110;
    localparam METEOR_DARK          = 4'b1111;

    reg [7:0] counter;

    always @* begin
        RGB     <= colorAdapter(colorCode);
        RED     <= RGB[23:16];
        GREEN   <= RGB[15:8];
        BLUE    <= RGB[7:0];
    end

    /*
        Color adapter
        Converts 4-bit colors to 24-bit output.
    */
    function [23:0] colorAdapter(input reg [3:0] pixel);
        begin
            case (pixel)
                FULLBLACK:          colorAdapter = 24'h000000;
                P1_BASE:            colorAdapter = 24'h16BCD7;
                P1_SHADE:           colorAdapter = 24'h289E9E;
                P2_BASE:            colorAdapter = 24'hED5FB4;
                P2_SHADE:           colorAdapter = 24'hC54B74;
                SHIP_BASE:          colorAdapter = 24'hCCCCCC;
                SHIP_SHADE:         colorAdapter = 24'hA5A5A5;
                EXPLOSION_BRIGHT:   colorAdapter = 24'hFCDE67;
                EXPLOSION_MID:      colorAdapter = 24'hF7AD3D;
                EXPLOSION_DIM:      colorAdapter = 24'hF9573E;
                P1_DAMAGED:         colorAdapter = 24'h0E3838;
                P2_DAMAGED:         colorAdapter = 24'h5E2438;
                SPACE:              colorAdapter = 24'h0E0E1E;
                STAR_SHADE:         colorAdapter = 24'h363042;
                FULLWHITE:          colorAdapter = 24'hFFFFFF;
                METEOR_DARK:        colorAdapter = 24'h7F7F7F;
                default:            colorAdapter = 24'h000000;
            endcase
        end
    endfunction
endmodule
