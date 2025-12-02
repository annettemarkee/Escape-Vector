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
    input wire [11:0] wordAddr,
    input      [15:0] data_out_b,
    // Output: Internal
    output reg [15:0] addr_b,
    output reg  [3:0] pixelToDraw,
    output reg        vga_req
);

    // -- -- Local Declarations
    localparam BUFFER_START     = 11'd0; // 16'hA200;    // 0 for test purposes

    localparam hSyncTime            = 11'd96;
    localparam hFrontTime           = 11'd16;
    localparam hBackTime            = 11'd48;
    localparam hBlankTime           = hBackTime + hSyncTime + hFrontTime;
    localparam hRowEnd              = 11'd799;

    localparam vSyncTime            = 11'd2;
    localparam vFrontTime           = 11'd10;
    localparam vBackTime            = 11'd33;
    localparam vBlankTime           = vBackTime + vSyncTime + vFrontTime;
    localparam vFrameEnd            = 11'd524;

    reg [15:0] wordMemory;
    reg  [3:0] pixel0, pixel1, pixel2, pixel3;

    wire prefetch_req = (vCount == vBlankTime - 11'd1 && hCount == hBlankTime - 11'd3);
    wire prefetch_get = (vCount == vBlankTime - 11'd1 && hCount == hBlankTime - 11'd2);
    wire prefetch_set = (vCount == vBlankTime - 11'd1 && hCount == hBlankTime - 11'd1);

    always @(posedge clock_px) begin
        // -- -- Reset
        if (reset) begin
            // Internal storage
            wordMemory          <= 15'd0;
            pixel0              <= 4'd0;
            pixel1              <= 4'd0;
            pixel2              <= 4'd0;
            pixel3              <= 4'd0;
            // Memory access
            vga_req             <= 1'd0;
            addr_b              <= BUFFER_START;
        end else begin

            // Address Selection
            if (prefetch_req)
                addr_b <= BUFFER_START + wordAddr;
            else
                addr_b <= BUFFER_START + wordAddr + 12'd1;

            // -- -- Fetch
            if (vga_req) begin
                if (prefetch_set) begin
                    pixel0 <= wordMemory[15:12];
                    pixel1 <= wordMemory[11:8];
                    pixel2 <= wordMemory[7:4];
                    pixel3 <= wordMemory[3:0];
                end
                else wordMemory <= data_out_b;
            end

            // -- -- Draw
            if (isDrawing) begin
                case (pCount)
                    0: pixelToDraw <= pixel0;
                    1: pixelToDraw <= pixel1;
                    2: begin
                        pixelToDraw <= pixel2;

                        if (rCount == 0)
                            vga_req         <= 1'd1;
                        else
                        if (rCount == 1) begin
                            vga_req         <= 1'd0;
                            // Prep next word
                            pixel0      <= wordMemory[15:12];
                            pixel1      <= wordMemory[11:8];
                            pixel3      <= wordMemory[3:0];
                        end
                        else
                            vga_req     <= 1'd0;
                    end
                    3: begin
                        pixelToDraw <= pixel3;

                        if (rCount == 4'd0)
                        pixel2 <= wordMemory[7:4];
                    end
                endcase
            end
            else pixelToDraw <= 4'b0000;
        end
    end
endmodule
