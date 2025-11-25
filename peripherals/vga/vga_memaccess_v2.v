module vga_memaccess_v2 (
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

    localparam BUFFER_START = 0; // 16'hA200;
    /*
    |* -- -- Address Calculation
    |* hCount and vCount are 640x480
    |* Desired display is 64x48
    |* 3072 pixels, 768 words
    |*/

    // At the end of a row, we need to loop back
    reg [5:0] currentX; // 0-63

    // At the end of 10 rows, we need to get new data
    reg [7:0] currentY; // 0-47

    // These values only increase every 10 ticks
    reg  [3:0] displayTick; // 0-9

    /*
    |* Which pixel of 4 in a word are we on?
    |* Each word contains 4 pixels
    |* A row of pixels is 64/4 = 16 words
    |* Every currentX, index moves up
    |* After 3, index returns to 0
    |*/
    reg  [1:0] pixelIndex; // 0-3

    // Current word goes up every 4 pixel indexes
    reg  [3:0] wordIndex; // 0-15
    wire [3:0] wordIndexNext = wordIndex + 1; // 1-16

    /*
    |* What address is the next word we need?
    |*/
    wire [9:0] addrNextWord = wordIndexNext + (currentY * 16); // 1-767

    reg firstPixelDone;

    reg [15:0] storedWord;

    always @(posedge clock_px) begin
        if (reset) begin
            currentX <= 0;
            currentY <= 0;
            displayTick <= 0;
            pixelIndex <= 0;
            wordIndex <= 0;
            addr_b <= BUFFER_START;
            firstPixelDone <= 0;
            storedWord <= 0;
            colorCode <= 0;
            vga_req <= 0;
        end
        else if (isDrawing) begin
            // -- -- Counter Logic
            if (displayTick < 9) displayTick <= displayTick + 1;
            else begin
                // 10th tick, new render
                displayTick <= 0;

                // currentX advances each render
                if (currentX < 63)  currentX <= currentX + 1;
                else begin
                    // Row end
                    currentX <= 0;
                    if (currentY < 47) currentY <= currentY + 1;
                    else begin
                        // Frame end
                        currentY <= 0;
                        firstPixelDone <= 0;
                        addr_b <= addrNextWord;
                    end
                end

                // pixelIndex advances each render
                if (pixelIndex < 3) pixelIndex <= pixelIndex + 1;
                else begin
                    pixelIndex <= 0;
                    if (wordIndex < 15) wordIndex <= wordIndex + 1;
                    else begin
                        wordIndex <= 0;
                    end
                end
            end
            // Output while drawing
            case (pixelIndex)
                0: colorCode <= storedWord[15:12];
                1: colorCode <= storedWord[11:8];
                2: colorCode <= storedWord[7:4];
                3: colorCode <= storedWord[3:0];
            endcase
        end
        else begin
            // Output while not drawing
            colorCode <= 4'b0000;
        end
        // After frame or reset, pull next data
        if (firstPixelDone) begin
            storedWord <= data_out_b;
            firstPixelDone <= 0;
            addr_b <= addrNextWord + BUFFER_START;
        end
    end
endmodule
