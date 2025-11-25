module vga_memaccess_v2 (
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

/*
|* -- -- Address Calculation
|* hCount and vCount are 640x480
|* Desired display is 64x48
|*/

// At the end of a row, we need to loop back
reg [5:0] currentX; // 0-63

// At the end of 10 rows, we need to get new data
reg [7:0] currentY; // 0-47

// These values only increase every 10 ticks
reg [4:0] displayTick; // 0-9

// Pixels must be requested BEFORE they're drawn
wire [11:0] nextPixel = currentX + (64 * currentY) + 1;

/*
|* Which pixel of 4 in a word are we on?
|* Each word contains 4 pixels
|* A row of pixels is 64/4 = 16 words
|* Every currentX, index moves up
|* After 3, index returns to 0
|*/
reg [1:0] pixelIndex; // 0-3

// Each word contains 4 pixels
// A row of pixels is 64/4 = 16 words
reg [3:0] wordX; // 0-15

/*
|* What address is the next word we need?
|* Each word contains 4 pixels
|*/

always @(posedge clock_px) begin
    if (reset) begin
        currentX <= 0;
        currentY <= 0;
        displayTick <= 0;
    end
    else if (isDrawing) begin
        if (displayTick < 9) displayTick <= displayTick + 1;
        else begin
            // 10th tick, new render
            displayTick <= 0;
            if (currentX < 63)  currentX <= currentX + 1;
            else begin
                // Row end
                currentX <= 0;
                currentY <= currentY + 1;
            end
        end
    end
    else begin
        // Spend porch time preparing for next frame
    end
end

endmodule
