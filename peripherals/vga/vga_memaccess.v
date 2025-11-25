/*
    Accesses memory for pixel color data.
*/
module vga_memaccess (
    // Input:  FPGA
    input             clock_px, reset,
    // Input:  Internal
    input wire        isDrawing,
    input wire [10:0] hCount, vCount,
    input      [15:0] data_out_b,
    // Output: Internal
    output reg [15:0] addr_b,
    output reg [3:0] colorCode,
    output reg        vgaUsingMemory
);
    // -- -- Local Parameters
    // Sizes and Offsets
    // TODO: Remove unused parameters when VGA is complete
    localparam MONITOR_WIDTH    = 640;
    localparam MONITOR_HEIGHT   = 480;
    localparam RENDER_WIDTH     = MONITOR_WIDTH / 10;           // Pixels, 64 for 640x480
    localparam RENDER_HEIGHT    = MONITOR_HEIGHT / 10;          // Pixels, 48 for 640x480
    localparam BUFFER_START     = 0; // 16'h1000;               // 0 for test purposes
    localparam WORDS_ROW        = RENDER_WIDTH / 4;             // 16 for 640x480

    // -- -- Local Variables
    wire  [7:0] xRender = (hCount / 10); // 0-63 plus blanking
    wire  [6:0] yRender = (vCount / 10); // 0-47 plus blanking

    wire  [1:0] pixelIndex = xRender[1:0]; // current pixel 0 1 2 3 in a given word
    wire [15:0] addr_word = (xRender / 4) + (WORDS_ROW * yRender);
    wire [15:0] addrNextWord = addr_word + 4;

    wire [15:0] wordIndex = (xRender >> 2) + (WORDS_ROW * yRender);
    reg  [15:0] fourPixelWord;           // current word data from RAM
    reg [15:0] wordDelayed;

    reg [1:0] pixelIndexDelayed;
    reg wasDrawing;

    // -- -- Clock Logic
    // TODO: Move color adapter logic to vga_colors, and just send vga_colors the current pixel's 4-bit code
    always @(posedge clock_px) begin
        if (reset) begin
            // Internal storage
            wordDelayed         <= 16'd0;
            pixelIndexDelayed   <= 2'd0;
            wasDrawing          <= 1'b0;
            // Memory access
            addr_b              <= BUFFER_START;
            vgaUsingMemory      <= 1'b0;
            // Output blank
            colorCode           <= 4'b0000;
        end else begin
            if (isDrawing) begin
                // Constantly pull from memory
                addr_b         <= BUFFER_START + wordIndex;
                vgaUsingMemory <= 1'b1;
            end else begin
                vgaUsingMemory <= 1'b0;
            end

            // Store delayed data
            wordDelayed         <= data_out_b;
            pixelIndexDelayed   <= pixelIndex;
            wasDrawing          <= isDrawing;

            // Use delayed data to render
            if (wasDrawing) begin
                case (pixelIndexDelayed)
                    2'd0: colorCode     <= wordDelayed[15:12];
                    2'd1: colorCode     <= wordDelayed[11:8];
                    2'd2: colorCode     <= wordDelayed[7:4];
                    2'd3: colorCode     <= wordDelayed[3:0];
                    default: colorCode  <= 4'b0000;
                endcase
            end else begin
                colorCode <= 4'b0000;
            end
        end
    end
endmodule
