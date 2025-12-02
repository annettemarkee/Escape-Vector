/*
    Generates timing signals (horizontal and vertical sync)
    Reports draw position
*/
module vga_timing (
    // Input:  FPGA
    input wire         clock_px, reset,
    // Output: External
    output reg         HSYNC, VSYNC,
    // Output: Internal
    output wire        isDrawing,
    output reg  [10:0] hCount, vCount,
    output reg   [3:0] rCount,
    output reg   [1:0] pCount,
    output reg  [11:0] wordAddr
);
    // -- -- Display Parameters
    // 640x480
    localparam MONITOR_WIDTH        = 640;
    localparam MONITOR_HEIGHT       = 480;

    localparam DRAW_WIDTH           = MONITOR_WIDTH - 1;
    localparam DRAW_HEIGHT          = MONITOR_HEIGHT - 1;

    // Horizontal
    localparam hSyncTime            = 96;
    localparam hFrontTime           = 16;
    localparam hBackTime            = 48;
    localparam hDrawStart           = hSyncTime + hFrontTime;
    localparam hDrawEnd             = hDrawStart + MONITOR_WIDTH;
    localparam hRowEnd              = hDrawEnd + hBackTime;

    // Vertical
    localparam vSyncTime            = 2;
    localparam vFrontTime           = 10;
    localparam vBackTime            = 33;
    localparam vDrawStart           = vSyncTime + vFrontTime;
    localparam vDrawEnd             = vDrawStart + MONITOR_HEIGHT;
    localparam vFrameEnd            = vDrawEnd + vBackTime;


    assign isDrawing =  (hCount >= hDrawStart && hCount < hDrawEnd) && 
                        (vCount >= vDrawStart && vCount < vDrawEnd);

    // Simple counting method
    always @(posedge clock_px) begin
        // Reset sets counters to 0, starting fresh
        if (reset) begin
            hCount      <= 0;
            vCount      <= 0;
            pCount      <= 0;
            rCount      <= 0;
            wordAddr    <= 0;
        end
        // Otherwise, system constantly advances
        else begin
            if (hCount == hRowEnd) begin
                // Row end
                hCount      <= 0;
                pCount      <= 0;
                rCount      <= 0;
                if (vCount == vFrameEnd) begin
                    vCount      <= 0;
                    wordAddr    <= 0;
                end
                else
                    vCount      <= vCount + 1;
            end
            else begin
                // Mid-row
                hCount <= hCount + 1;
                if (isDrawing) begin
                    
                    if (rCount < 9) begin
                        rCount      <= rCount + 1;   
                    end
                    else begin
                        rCount      <= 0;

                        if (pCount < 3) 
                            pCount      <= pCount + 1;
                        else begin
                            pCount      <= 0;
                            wordAddr    <= wordAddr + 1;
                        end
                    end
                end
            end
        end
    end

    always @* begin
        HSYNC = ~((hCount <  hSyncTime));
        VSYNC = ~((vCount <  vSyncTime));
    end
endmodule
