module Register(D_in, wEnable, reset, clk, r
    );
	 input [3:0] D_in;
	 input clk, wEnable, reset;
	 output reg [3:0] r;
	 
 always @( posedge clk )
	begin
	if (reset) r <= 4'b0000;
	else
		begin			
			if (wEnable)
				begin
					r <= D_in;
				end
			else
				begin
					r <= r;
				end
		end
	end
endmodule