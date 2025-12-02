/*
    Generates timing signals (horizontal and vertical sync)
    Structure:
    VFRONTPORCH
    VSYNC
    VBACKPORCH
    HFRONTPORCH | HSYNC | HBACKPORCH | DRAW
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
    localparam MONITOR_WIDTH        = 11'd640;
    localparam MONITOR_HEIGHT       = 11'd480;

    // Horizontal
    localparam hSyncTime            = 11'd96;
    localparam hFrontTime           = 11'd16;
    localparam hBackTime            = 11'd48;
    localparam hBlankTime           = hFrontTime + hSyncTime + hBackTime;
    localparam hRowEnd              = 11'd799;

    // Vertical
    localparam vSyncTime            = 11'd2;
    localparam vFrontTime           = 11'd10;
    localparam vBackTime            = 11'd33;
    localparam vBlankTime           = vFrontTime + vSyncTime + vBackTime;
    localparam vFrameEnd            = 11'd524;


    assign isDrawing =  (hCount >= hBlankTime && hCount <= hRowEnd) &&
                        (vCount >= vBlankTime && vCount <= vFrameEnd);

    // Simple counting method
    always @(posedge clock_px) begin
        // Reset sets counters to 0, starting fresh
        if (reset) begin
            hCount      <= 11'd0;
            vCount      <= 11'd0;
            pCount      <=  2'd0;
            rCount      <=  4'd0;
            wordAddr    <= 11'd0;
        end
        else begin
            // Non-reset
            if (hCount < hRowEnd) begin
                // Mid-row
                hCount <= hCount + 11'd1;

                if (isDrawing) begin
                    if (rCount < 4'd9) begin
                        rCount      <= rCount + 4'd1;
                    end
                    else begin
                        rCount      <= 4'd0;
                        if (pCount < 2'd3)
                            pCount      <= pCount + 2'd1;
                        else begin
                            pCount      <= 2'd0;
                            wordAddr    <= wordAddr + 12'd1;
                        end
                    end
                end
            end else begin
                // Row end
                hCount      <= 11'd0;
                pCount      <= 2'd0;
                rCount      <= 4'd0;

                if (vCount == vFrameEnd) begin
                    vCount      <= 11'd0;
                    wordAddr    <= 11'd0;
                end
                else
                    vCount <= vCount + 11'd1;
            end
        end
    end

    always @* begin
        HSYNC = ~((hCount >= hFrontTime) &&
            (hCount < hSyncTime + hBackTime));
        VSYNC = ~((vCount >= vFrontTime) && (vCount < vSyncTime + vBackTime));
    end
endmodule
