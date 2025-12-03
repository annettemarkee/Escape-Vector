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
    input wire        vga_grant,
    // Output: Internal
    output reg [15:0] addr_b,
    output reg  [3:0] pixelToDraw,
    output reg        vga_req,
    output reg        vga_req_done
);
    localparam BUFFER_START     = 16'hA200;    // 0 for test purposes

    // -- -- Local Variables
    // Pixel position (64x48 res)
    wire  [9:0] xRender     = (hCount / 10);        // 0-63 plus blanking, 2D X
    wire  [9:0] yRender     = (vCount / 10);        // 0-47 plus blanking, 2D Y
    wire [12:0] xyRender    = xRender + (64 * yRender); // 0-3071, 1D

    wire [11:0] wordAddr    = (xyRender / 4);       // 0-767
    reg  [15:0] wordMemory;

    reg [3:0] pixel0, pixel1, pixel2, pixel3;
    reg hasRetrievedMemory;
    reg memoryTimer;

    // -- -- Clock Logic
    always @(posedge clock_px) begin
        if (reset) begin
            // Internal storage
            wordMemory          <= 0;
            pixel0              <= 0;
            pixel1              <= 0;
            pixel2              <= 0;
            pixel3              <= 0;
            hasRetrievedMemory  <= 1'd0;
            memoryTimer         <= 1'd0;
            // Memory access
            addr_b              <= BUFFER_START;
            vga_req             <= 0;
            vga_req_done        <= 0;
            // Output blank
            pixelToDraw         <= 4'b0000;
        end else begin
            addr_b <= BUFFER_START + wordAddr + 1;
            if (vga_req) wordMemory <= data_out_b;
            end
            if (isDrawing) begin
                case (pCount)
                    0: begin
                        pixelToDraw     <= pixel0;
                        if (rCount == 0) begin
                            // Set final pixel before memory retrieval
                            pixel3 <= wordMemory[3:0];
                            vga_req <= 1'd1;
                            vga_req_done <= 0;
                        end
                        else begin
                            // Only retrieve from memory once
                            if (!hasRetrievedMemory) begin
                                if (vga_grant) begin
                                    if (memoryTimer == 0) begin
                                        // Wait 1 tick for memory retrieval
                                        vga_req             <= 1'd0;
                                        vga_req_done        <= 1'd0;
                                        memoryTimer         <= memoryTimer + 1'd1;
                                    end
                                    else if (memoryTimer == 1) begin
                                        // Memory loaded, stop requesting
                                        vga_req             <= 1'd0;
                                        vga_req_done        <= 1'd1;
                                        memoryTimer         <= memoryTimer + 1'd1;

                                        // Set remaining pixels, except current one
                                        pixel1              <= wordMemory[11:8];
                                        pixel2              <= wordMemory[7:4];

                                        hasRetrievedMemory  <= 1'd1;
                                    end
                                end
                            end
                            else begin
                                vga_req         <= 1'd0;
                                vga_req_done    <= 1'd1;
                                memoryTimer     <= 1'd0;
                            end
                        end
                    end
                    1: begin
                        pixelToDraw     <= pixel1;
                        if (rCount == 0)
                            pixel0      <= wordMemory[15:12];
                    end
                    2: pixelToDraw      <= pixel2;
                    3: pixelToDraw      <= pixel3;
                endcase
            end else begin
                // Blanking state
                pixelToDraw     <= 4'b0000;
            end
        end
endmodule
