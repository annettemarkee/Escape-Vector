/*
    Accesses memory for pixel color data.
*/
module vga_memaccess (
    // Input:  FPGA
    input             clock_px, reset,
    // Input:  Internal
    input wire        isDrawing,
    input wire [10:0] hCount, vCount,
    input wire  [3:0] rCount,
    input wire  [1:0] pCount,
    input      [15:0] data_out_b,
    // Output: Internal
    output reg [15:0] addr_b,
    output reg  [3:0] pixelToDraw,
    output reg        vga_req
);
    localparam BUFFER_START     = 0; // 16'hA200;    // 0 for test purposes

    // -- -- Local Variables
    // Pixel position (64x48 res)
    wire  [9:0] xRender     = (hCount / 10);        // 0-63 plus blanking, 2D X
    wire  [9:0] yRender     = (vCount / 10);        // 0-47 plus blanking, 2D Y
    wire [12:0] xyRender    = xRender + (64 * yRender); // 0-3071, 1D
    // Indices
    wire  [4:0] tenIndex    = (hCount) % 10;
    wire [11:0] wordAddr    = (xyRender / 4);       // 0-767
    reg  [15:0] wordMemory;

    reg [3:0] pixel0, pixel1, pixel2, pixel3;

    wire prefetchTime = (hCount == 0) && (vCount == 0);
    reg prefetchDone;

    // -- -- Clock Logic
    always @(posedge clock_px) begin
        if (reset) begin
            // Internal storage
            wordMemory          <= 0;
            pixel0              <= 0;
            pixel1              <= 0;
            pixel2              <= 0;
            pixel3              <= 0;
            prefetchDone        <= 0;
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
                    pixel0 <= data_out_b[15:12];
                    pixel1 <= data_out_b[11:8];
                    pixel2 <= data_out_b[7:4];
                    pixel3 <= data_out_b[3:0];
                    prefetchDone <= 1;
                    addr_b <= BUFFER_START + 1;
                end
                else begin
                    wordMemory <= data_out_b;
                end
            end
            if (isDrawing) begin
                case (pCount)
                    0: begin
                        pixelToDraw     <= pixel0;
                        if (rCount == 0) begin
                            // Request next word
                            addr_b          <= BUFFER_START + wordAddr + 1;
                            vga_req         <= 1;
                            if (xyRender > 4) pixel3 <= wordMemory[3:0];
                        end
                        else
                            vga_req <= 0;
                    end
                    1: begin
                        pixelToDraw     <= pixel1;
                        if (rCount == 0)
                            pixel0 <= wordMemory[15:12];
                    end
                    2: begin
                        pixelToDraw     <= pixel2;
                        if (rCount == 0)
                            pixel1 <= wordMemory[11:8];
                    end
                    3: begin
                        pixelToDraw     <= pixel3;
                        if (rCount == 0)
                            pixel2 <= wordMemory[7:4];
                    end
                    default: begin
                        pixelToDraw     <= 4'b0000;
                    end
                endcase
            end else begin
                // Blanking state
                pixelToDraw     <= 4'b0000;
            end
        end
    end
endmodule
