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
    output reg [3:0]  colorCode,
    output reg        vga_req   
);
    // -- -- Local Parameters
    // Sizes and Offsets
    // TODO: Remove unused parameters when VGA is complete
    localparam MONITOR_WIDTH    = 640;
    localparam MONITOR_HEIGHT   = 480;
    localparam RENDER_WIDTH     = MONITOR_WIDTH / 10;           // Pixels, 64 for 640x480
    localparam RENDER_HEIGHT    = MONITOR_HEIGHT / 10;          // Pixels, 48 for 640x480
    localparam BUFFER_START     = 0; // 16'hA200;               // 0 for test purposes
    localparam WORDS_ROW        = RENDER_WIDTH / 4;             // 16 for 640x480

    // -- -- Local Variables
    wire  [7:0] xRender = (hCount / 10); // 0-63 plus blanking
    wire  [6:0] yRender = (vCount / 10); // 0-47 plus blanking
    wire [12:0] xyRender = xRender + (64 * yRender); // current pixel position

    wire  [1:0] pixelIndex = xRender[1:0]; // current pixel 0 1 2 3 in a given word

    wire [15:0] wordIndex = xyRender / 4;
    reg  [15:0] wordDelayed;

    reg wasDrawing;

    reg [15:0] wordBuffer;

    // -- -- Clock Logic
    always @(posedge clock_px) begin
        if (reset) begin
            // Internal storage
            wordDelayed         <= 16'd0;
            wasDrawing          <= 1'b0;
            wordBuffer           <= 0;
            // Memory access
            addr_b              <= BUFFER_START;
            vga_req       <= 1'b0;
            // Output blank
            colorCode           <= 4'b0000;
        end else begin
            if (isDrawing) begin
                // Constantly pull from memory
                //addr_b         <= BUFFER_START + wordIndex;
                vga_req  <= 1'b1;
            end else begin
                vga_req  <= 1'b0;
            end

            // Store delayed data
            // wordDelayed         <= data_out_b;
            wasDrawing          <= isDrawing;

            // Use delayed data to render
            if (isDrawing) begin
                case (pixelIndex)
                    0: begin
                        colorCode       <= wordDelayed[15:12];
                    end
                    1: begin
                        colorCode       <= wordDelayed[11:8];
                        addr_b          <= BUFFER_START + wordIndex + 1;
                    end
                    2: begin
                        colorCode       <= wordDelayed[7:4];
                        wordBuffer      <= data_out_b;
                    end
                    3: begin
                        colorCode       <= wordDelayed[3:0];
                        wordDelayed     <= wordBuffer;
                    end
                    default: begin
                        colorCode       <= 4'b0000;
                        addr_b          <= BUFFER_START + wordIndex;
                        wordDelayed     <= data_out_b;
                    end
                endcase
            end else begin
                // Blanking state
                colorCode <= 4'b0000;
                addr_b                  <= BUFFER_START + wordIndex;
                wordDelayed             <= data_out_b;
            end
        end
    end
endmodule
