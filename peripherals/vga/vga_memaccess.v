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
    output reg [3:0]  pixelToDraw,
    output reg        vga_req
);
    localparam BUFFER_START     = 0; // 16'hA200;    // 0 for test purposes

    // -- -- Local Variables
    // Pixel position (64x48 res)
    wire  [9:0] xRender     = (hCount / 10);        // 0-63 plus blanking, 2D X
    wire  [9:0] yRender     = (vCount / 10);        // 0-47 plus blanking, 2D Y
    wire [12:0] xyRender    = xRender + (64 * yRender); // 0-3071, 1D
    // Indices
    wire  [1:0] pixelIndex  = (xRender) % 4;    // current pixel 0 1 2 3 in a given word
    wire  [4:0] tenIndex    = (hCount) % 10;
    wire [11:0] wordAddr    = (xyRender / 4);       // 0-767
    reg  [15:0] wordCurrent;
    reg  [15:0] wordBuffer;
    reg  [15:0] wordMemory;

    reg fetchDone;
    reg [3:0] finalPixel;

    wire prefetchTime = (hCount == 0) && (vCount == 0);
    reg prefetchDone;

    // -- -- Clock Logic
    always @(posedge clock_px) begin
        if (reset) begin
            // Internal storage
            wordCurrent         <= 0;
            wordBuffer          <= 0;
            wordMemory          <= 0;
            fetchDone        <= 0;
            finalPixel          <= 0;
            prefetchDone <= 0;
            // Memory access
            addr_b              <= BUFFER_START;
            vga_req             <= 0;
            // Output blank
            pixelToDraw         <= 4'b0000;
        end else begin
            if (prefetchTime) begin
                addr_b <= BUFFER_START;
                vga_req <= 1;
                prefetchDone <= 0;
            end
            if (vga_req) begin
                if (!prefetchDone) begin
                    wordCurrent <= data_out_b;
                    prefetchDone <= 1;
                    addr_b <= BUFFER_START + 1;
                end
                else begin
                    wordMemory <= data_out_b;
                end
            end
            if (isDrawing) begin
                case (pixelIndex)
                    0: begin
                        pixelToDraw     <= wordCurrent[15:12];
                        // Request next word
                        addr_b          <= BUFFER_START + wordAddr + 1;
                        vga_req         <= 1;
                        fetchDone       <= 0;
                        finalPixel      <= wordCurrent[3:0];
                    end
                    1: begin
                        pixelToDraw     <= wordCurrent[11:8];
                        // Retrieve next word
                        if (!fetchDone) begin
                            fetchDone   <= 1;
                            vga_req     <= 0;
                        end
                    end
                    2: begin
                        pixelToDraw     <= wordCurrent[7:4];
                        wordBuffer      <= wordMemory;
                    end
                    3: begin
                        pixelToDraw     <= finalPixel;
                        wordCurrent     <= wordBuffer;
                        fetchDone       <= 0;
                    end
                    default: begin
                        pixelToDraw     <= wordCurrent[15:12];
                        // Request next word
                        addr_b          <= BUFFER_START + wordAddr;
                        vga_req         <= 1;
                        fetchDone       <= 0;
                        finalPixel      <= wordCurrent[3:0];
                    end
                endcase
            end else begin
                // Blanking state
                pixelToDraw     <= 4'b0000;/*
                if (xRender > 63 && yRender > 47) begin
                    vga_req <= 1;
                    addr_b <= BUFFER_START;
                end
                else vga_req <= 0;*/
            end
        end
    end
endmodule
