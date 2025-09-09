module bcd_to_sev_seg(bcd,seven_seg);

input [3:0] bcd;
output reg [6:0] seven_seg;

always @* begin
    case (bcd)
        4'h0: seven_seg = ~7'b1111110; // 0
        4'h1: seven_seg = ~7'b0110000; // 1
        4'h2: seven_seg = ~7'b1101101; // 2
        4'h3: seven_seg = ~7'b1111001; // 3
        4'h4: seven_seg = ~7'b0110011; // 4
        4'h5: seven_seg = ~7'b1011011; // 5
        4'h6: seven_seg = ~7'b1011111; // 6
        4'h7: seven_seg = ~7'b1110000; // 7
        4'h8: seven_seg = ~7'b1111111; // 8
        4'h9: seven_seg = ~7'b1110011; // 9
        4'hA: seven_seg = ~7'b1110111; // A
        4'hB: seven_seg = ~7'b0011111; // b
        4'hC: seven_seg = ~7'b1001110; // C
        4'hD: seven_seg = ~7'b0111101; // d
        4'hE: seven_seg = ~7'b1001111; // E
        4'hF: seven_seg = ~7'b1000111; // F
        default: seven_seg = ~7'b0000000;
    endcase
end
 end
endmodule