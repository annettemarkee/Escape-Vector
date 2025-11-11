// CPU driver fsm
// 2025_10_23 -- Only for simplified control path, needs to add many control signals and states

module driver_fsm (
    input clock,
    input reset,
    input [15:0] instruction,

    // Controll to tell the pc_enable it should increment this clock edge
    output reg pc_enable,
    output reg [15:0] regbank_enable,
    output reg store_selector_control,
    output reg flags_enable,
    output reg alu_mux_selector,

    // output to tell the instruction register it should caputre this clock edge
    output reg ir_enable
    );

    `include "./constants.vinc"

    reg [3:0] state;
    localparam S0_FETCH     = 4'h0;
    localparam S1_DECODE    = 4'h1;
    localparam S2_RTYPE_EXEC_WB = 4'h2;
    localparam S3_STORE_EXEX = 4'h3;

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
            S1_DECODE: begin
                // compare the 12b opcode with the parameter
                if (instruction[15:4] == OP_STOR) begin
                    state <= S3_STORE_EXEX;
                end else if (instruction[15:4] == OP_LOAD) begin
                    state <= S2_RTYPE_EXEC_WB; // TODO: not real yet
                end else begin
                    state <= S2_RTYPE_EXEC_WB;
                end
            end

            S2_RTYPE_EXEC_WB: state <= S0_FETCH;

            default:  state <= S0_FETCH;
        endcase
    end

    // Define a combinational situation to have the decoded reg enable signals
    // for reg B
    wire [15:0] reg_array_to_r_type_wb_enable;
    decoder_4_16 decoder_instance (
        .input_encoded(instruction[3:0]),
        .output_decoded(reg_array_to_r_type_wb_enable)
    );

    // outputs based on state
    always @(state) begin
        case (state)
            S0_FETCH: begin
                pc_enable <= 1'b0;
                ir_enable <= 1'b0;
                store_selector_control <= 1'b0;
                regbank_enable <= 16'h0000;
                flags_enable <= 0;
            end

            S1_DECODE: begin
                pc_enable <= 1'b0;
                ir_enable <= 1'b1;
                store_selector_control <= 1'b0;
                regbank_enable <= 16'h0000;
                flags_enable <= 0;
            end

            S2_RTYPE_EXEC_WB: begin
                pc_enable <= 1'b1;
                ir_enable <= 1'b0;
                store_selector_control <= 1'b0;
                regbank_enable <= reg_array_to_r_type_wb_enable;
                flags_enable <= 1;

            end

            S3_STORE_EXEX: begin
                pc_enable <= 1'b1;
                ir_enable <= 1'b0;
                store_selector_control <= 1'b0;
                regbank_enable <= 16'h0000;
                flags_enable <= 0;

            end

            // need to add states for store and set signals correctly i.e. alu_mux_selector.



        endcase
    end

endmodule
