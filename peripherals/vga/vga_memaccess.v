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
    localparam BUFFER_START     = 0; // 16'hA200;    // 0 for test purposes

    localparam hSyncTime        = 96;
    localparam hFrontTime       = 16;
    localparam hBackTime        = 48;
    localparam hDrawStart       = hSyncTime + hFrontTime;

    reg  [15:0] wordMemory;
    reg [3:0] pixel0, pixel1, pixel2, pixel3;

    wire prefetch_req = (vCount == 0 && hCount == hDrawStart - 3);
    wire prefetch_get = (vCount == 0 && hCount == hDrawStart - 2);
    wire prefetch_set = (vCount == 0 && hCount == hDrawStart - 1);

    // -- Address Definition
    always @* begin
        if (prefetch_req)
            addr_b <= BUFFER_START + wordAddr;
        else
            addr_b <= BUFFER_START + wordAddr + 1;

        if (isDrawing) begin
            case (pCount)
                0: pixelToDraw <= pixel0;
                1: pixelToDraw <= pixel1;
                2: pixelToDraw <= pixel2;
                3: pixelToDraw <= pixel3;
            endcase
        end
        else pixelToDraw <= 4'b0000;
    end

    always @(posedge clock_px) begin
        // -- -- Reset
        if (reset) begin
            // Internal storage
            wordMemory          <= 0;
            pixel0              <= 0;
            pixel1              <= 0;
            pixel2              <= 0;
            pixel3              <= 0;
            // Memory access
            vga_req             <= 0;
        end else begin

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
                if (pCount == 2) begin
                    if (rCount == 0)
                        vga_req         <= 1;
                    else
                    if (rCount == 1) begin
                        vga_req         <= 0;
                        // Prep next word
                        pixel0      <= wordMemory[15:12];
                        pixel1      <= wordMemory[11:8];
                        pixel3      <= wordMemory[3:0];
                    end
                    else
                        vga_req     <= 0;
                end
                else if (pCount == 3) begin
                    if (rCount == 0)
                        pixel2 <= wordMemory[7:4];
                end
            end
        end
    end
endmodule
