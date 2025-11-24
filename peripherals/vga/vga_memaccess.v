/*
    Transfers frame buffer data to vga_colors.
*/
module vga_memaccess (
    // Input: FPGA
    input              clock_px, reset,
    // Input: vga_timing
    input wire         isDrawing,
    input wire  [10:0] hCount, vCount,
    // Input: dual_port_ram
    input       [15:0] data_out_b,
    // Output: dual_port_ram
    output reg  [15:0] addr_b,
    // Output: vga_colors
    output reg  [23:0] pixelData,
    // Output: ADC
    output reg         vgaUsingMemory
);
    // -- -- Local Parameters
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
    // Sizes and Offsets
    localparam MONITOR_WIDTH    = 640;
    localparam MONITOR_HEIGHT   = 480;
    localparam RENDER_WIDTH     = MONITOR_WIDTH / 10;           // Pixels, 64 for 640x480
    localparam RENDER_HEIGHT    = MONITOR_HEIGHT / 10;          // Pixels, 48 for 640x480
    localparam BUFFER_START     = 0; // 16'h1000;               // 0 for test purposes
    localparam WORDS_ROW        = RENDER_WIDTH / 4;             // 16 for 640x480
    localparam WORDS_FRAME      = WORDS_ROW * RENDER_HEIGHT;    // 768 for 640x480

    // -- -- Local Variables
    wire [7:0] xRender = (hCount / 10); // 0-63 plus blanking
    wire [6:0] yRender = (vCount / 10); // 0-47 plus blanking

    wire [1:0] pixelIndex = xRender[1:0];
    wire [15:0] addr_word = (xRender / 4) + (WORDS_ROW * yRender);
    wire [15:0] addrNextWord = addr_word + 4;

    reg [1:0] pixelIndex;
    assign pixelIndex = (xRender % 4);   // current pixel 0 1 2 3 in a given word
    reg [15:0] fourPixelWord;            // current word data from RAM

    reg [1:0] state;
    localparam REQUEST_WORD = 2'b00;
    localparam LOAD_WORD    = 2'b01;
    localparam DISPLAY_WORD = 2'b10;

    always @(posedge clock_px) begin
        // Reset: Start of frame buffer, blank pixelData, go get memory
        if (reset) begin
            fourPixelWord   <= 0;
            nextWord        <= 0;
            vgaUsingMemory  <= 0;
            addr_b <= BUFFER_START;
            pixelData <= colorAdapter(FULLBLACK);
        end
        else begin
            if (isDrawing) begin
                case (pixelIndex)
                    0: begin
                        // Draw pixel 0
                        pixelData <= colorAdapter(fourPixelWord[15:12]);
                        // Request next word
                        vgaUsingMemory <= 1;
                        addr_b <= addrNextWord + BUFFER_START;
                    end
                    1: begin
                        // Draw pixel 1
                        pixelData <= colorAdapter(fourPixelWord[11:8]);
                        // Retrieve next word
                        vgaUsingMemory <= 0;
                        nextWord <= data_out_b;
                    end
                    2: begin
                        // Draw pixel 2
                        pixelData <= colorAdapter(fourPixelWord[7:4]);
                    end
                    3: begin
                        // Draw pixel 3
                        pixelData <= colorAdapter(fourPixelWord[3:0]);
                        // Transfer nextWord into fourPixelWord
                        fourPixelWord <= nextWord;
                    end
                endcase
            end
            else begin
                // do blanking
                pixelData <= colorAdapter(FULLBLACK);
            end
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
