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
    localparam BUFFER_START     = 0; // 16'hA200;    // 0 for test purposes
    
    localparam hSyncTime        = 96;
    localparam hFrontTime       = 16;
    localparam hBackTime        = 48;
    localparam hDrawStart       = hSyncTime + hFrontTime;

    // -- -- Local Variables
    reg  [15:0] wordMemory;
    reg [3:0] pixel0, pixel1, pixel2, pixel3;

    always @* begin
        if (isDrawing)  addr_b <= BUFFER_START + wordAddr + 1;
        else            addr_b <= BUFFER_START + wordAddr;
    end

    // -- -- Clock Logic
    always @(posedge clock_px) begin
        if (reset) begin
            // Internal storage
            wordMemory          <= 0;
            pixel0              <= 0;
            pixel1              <= 0;
            pixel2              <= 0;
            pixel3              <= 0;
            // Memory access
            vga_req             <= 1;
            // Output blank
            pixelToDraw         <= 4'b0000;
        end else begin
            if (vga_req) begin
                // Prefetch
                if (hCount < hDrawStart) wordMemory <= data_out_b;
                if (hCount == hDrawStart - 1) begin
                    pixel0 <= wordMemory[15:12];
                    pixel1 <= wordMemory[11:8];
                    pixel2 <= wordMemory[7:4];
                    pixel3 <= wordMemory[3:0];
                end
                // Mid-row fetch
                else begin
                    wordMemory <= data_out_b;
                end
            end
            if (isDrawing) begin
                case (pCount)
                    0: begin
                        pixelToDraw     <= pixel0;
                        if (rCount == 0)
                            pixel3 <= wordMemory[3:0];
                    end
                    1: begin
                        pixelToDraw     <= pixel1;
                    end
                    2: begin
                        pixelToDraw     <= pixel2;
                    end
                    3: begin
                        pixelToDraw     <= pixel3;
                        if (rCount == 0) begin
                            // Pull next word
                            vga_req         <= 1; 
                        end else
                        if (rCount == 1) begin
                            vga_req         <= 0;
                            // Prep next word
                            pixel0          <= wordMemory[15:12];
                            pixel1          <= wordMemory[11:8];
                            pixel2          <= wordMemory[7:4];
                        end
                    end
                    default: begin
                        pixelToDraw     <= 4'b0000;
                    end
                endcase
            end else begin
                // Blanking state
                pixelToDraw     <= 4'b0000;
                if (hCount == hDrawStart - 2)
                    vga_req <= 1;
                else vga_req <= 0;
            end
        end
    end
endmodule
