// CPU driver fsm
// 2025_10_23 -- Only for simplified control path, needs to add many control signals and states

module driver_fsm (
    input clock,
    input reset,
    input [15:0] instruction,

    // Controll to tell the pc_enable it should increment this clock edge
    output reg pc_enable,
    output reg [15:0] regbank_enable,
    output reg flags_enable,

    // output to tell the instruction register it should caputre this clock edge
    output ir_enable
    );

    reg [3:0] state;
    localparam S0_FETCH     = 4'h0;
    localparam S1_DECODE    = 4'h1;
    localparam S2_RTYPE_EXEC_WB = 4'h2;

	 wire ir_enable = 0;
	 
    // Next state logic
    always @(posedge clock) begin
        if (reset) begin
            state <= 0;
        end

        case (state)
            S0_FETCH: state <= S1_DECODE;

            // This is a cursed magic number check to see if we're running
            // an r-type instruction. This should in theory be broken out to be
            // a parameterised list of which top-4 opcode bits mean r-type
            S1_DECODE: if (instruction[15:12] == 4'b0000) begin
                state <= S2_RTYPE_EXEC_WB;
            end

            S2_RTYPE_EXEC_WB: state <= S0_FETCH;

            default:  state <= S0_FETCH;
        endcase
    end

    // Define a combinational situation to have the decoded reg enable signals
    // for reg B
    wire [15:0] reg_array_to_r_type_wb_enable;
    decoder_4_16 decoder_instance (
        .input_encoded(instruction[7:4]),
        .output_decoded(reg_array_to_r_type_wb_enable)
    );

    // outputs based on state
    always @(state, reg_array_to_r_type_wb_enable) begin
        case (state)
            S0_FETCH: begin
                pc_enable <= 1'b0;
                regbank_enable <= 16'h0000;
                flags_enable <= 0;

            end
            S1_DECODE: begin
                pc_enable <= 1'b0;
                regbank_enable <= 16'h0000;
                flags_enable <= 0;

            end
            S2_RTYPE_EXEC_WB: begin
                pc_enable <= 1'b1;
                regbank_enable <= reg_array_to_r_type_wb_enable;
                flags_enable <= 1;

            end



        endcase
    end

endmodule
