// CPU driver fsm
// 2025_10_23 -- Only for simplified control path, needs to add many control signals and states

module driver_fsm (
    input clock,
    input reset,
    input [15:0] instruction,

    input [15:0] flags,
    input [15:0] IR_value,

    // Controll to tell the pc_enable it should increment this clock edge
    output reg pc_enable,
    output reg [15:0] regbank_enable,
    output reg store_selector_control,
    output reg flags_enable,
    output reg alu_mux_selector,
    output reg alu_flags_mux_selector,
    output reg adc_selector,
    output reg timer_selector,
    output reg memory_port_a_enable,
    output reg pc_mux_sel,
    output reg flags_cmp_value,

    // output to tell the instruction register it should caputre this clock edge
    output reg ir_enable
);

    `include "./constants.vinc"

    reg [3:0] state;
    localparam S0_FETCH = 4'h0;
    localparam S1_DECODE = 4'h1;
    localparam S2_RTYPE_EXEC_WB = 4'h2;
    localparam S3_STORE_EXEX = 4'h3;
    localparam S4_LOAD = 4'h4;
    localparam S5_D_OUT_TO_REG = 4'h5;
    localparam S6_JUMP = 4'h6;


    // Next state logic
    always @(posedge clock) begin
        if (reset) begin
            state <= 0;
        end else begin
            case (state)
                S0_FETCH: state <= S1_DECODE;

                // This is a cursed magic number check to see if we're running
                // an r-type instruction. This should in theory be broken out to be
                // a parameterised list of which top-4 opcode bits mean r-type
                S1_DECODE: begin
                    $display("instruction: %b, stor: %b, load: %b", instruction[15:8],
                             OP_STOR[11:4], OP_LOAD[11:4]);
                    if (instruction[15:8] === OP_STOR[11:4]) begin
                        state <= S3_STORE_EXEX;
                    end else if (instruction[15:8] === OP_LOAD[11:4]) begin
                        state <= S4_LOAD;
                    end else if ((instruction[15:8] === OP_JUMP_ABSOLUTE[11:4])  ||
                        (instruction[15:8] === OP_JUMP_BZN[11:4])              ||
                        (instruction[15:8] === OP_BGT[11:4])              ||
                        (instruction[15:8] === OP_BGTE[11:4])              ||
                        (instruction[15:8] === OP_BLT[11:4])              ||
                        (instruction[15:8] === OP_BLTE[11:4])              ||
                        (instruction[15:8] === OP_BA[11:4])              ||
                        (instruction[15:8] === OP_BAE[11:4])              ||
                        (instruction[15:8] === OP_BB[11:4])              ||
                        (instruction[15:8] === OP_BBE[11:4])              ||
                        (instruction[15:8] === OP_JUMP_BZE[11:4])) begin
                        state <= S6_JUMP;
                    end else begin
                        state <= S2_RTYPE_EXEC_WB;
                    end
                end

                S2_RTYPE_EXEC_WB: state <= S0_FETCH;

                S4_LOAD: state <= S5_D_OUT_TO_REG;

                S5_D_OUT_TO_REG: state <= S0_FETCH;

                S6_JUMP: state <= S0_FETCH;

                default: state <= S0_FETCH;
            endcase
        end
    end

    // Define a combinational situation to have the decoded reg enable signals
    // for reg B
    wire [15:0] reg_array_to_r_type_wb_enable;
    decoder_4_16 decoder_instance_reg_to_reg (
        .input_encoded (instruction[3:0]),
        .output_decoded(reg_array_to_r_type_wb_enable)
    );

    // Same decoded logic but here reg enable is based on store instruction (reg A)
    wire [15:0] reg_to_load_memory_value_wb_enable;
    decoder_4_16 decoder_instance_store (
        .input_encoded (IR_value[3:0]),
        .output_decoded(reg_to_load_memory_value_wb_enable)
    );

    // outputs based on state
    always @(state, reg_array_to_r_type_wb_enable, reg_to_load_memory_value_wb_enable) begin
        case (state)
            S0_FETCH: begin
                pc_enable <= 1'b0;
                ir_enable <= 1'b0;
                pc_mux_sel <= 1'b0;
                alu_mux_selector <= 1'b0;
                store_selector_control <= 1'b0;
                regbank_enable <= 16'h0000;
                flags_enable <= 0;
                memory_port_a_enable <= 0;
                flags_cmp_value <= 0;
                alu_flags_mux_selector <= 1'b0;
                adc_selector <= 0;
                timer_selector <= 0;

            end
            S1_DECODE: begin
                pc_enable <= 1'b0;
                ir_enable <= 1'b1;
                pc_mux_sel <= 1'b0;
                alu_mux_selector <= 1'b0;
                store_selector_control <= 1'b0;
                regbank_enable <= 16'h0000;
                flags_enable <= 0;
                memory_port_a_enable <= 0;
                flags_cmp_value <= 0;
                alu_flags_mux_selector <= 1'b0;
                adc_selector <= 0;
                timer_selector <= 0;
            end
            S2_RTYPE_EXEC_WB: begin
                pc_enable <= 1'b1;
                ir_enable <= 1'b0;
                pc_mux_sel <= 1'b0;
                alu_mux_selector <= 1'b0;
                store_selector_control <= 1'b0;
                if (instruction[15:8] === OP_CMP[11:4] || instruction[15:12] === OP_CMPI[11:8]) begin
                    regbank_enable <= 0;
                    alu_flags_mux_selector <= 1'b0;
                    adc_selector <= 0;
                    timer_selector <= 0;
                end else if (instruction[15:8] === OP_FLGS[11:4]) begin
                    regbank_enable <= reg_array_to_r_type_wb_enable;
                    alu_flags_mux_selector <= 1'b1;  // mux selects FLAGS instead of ALU result
                    adc_selector <= 0;
                    timer_selector <= 0;
                end else if (instruction[15:8] === OP_ADC[11:4]) begin
                    alu_flags_mux_selector <= 1'b0;
                    regbank_enable <= reg_array_to_r_type_wb_enable;
                    adc_selector <= 1;
                    timer_selector <= 0;
                end else if (instruction[15:8] === OP_TIMER[11:4]) begin
                    $display("why are you here");
                    alu_flags_mux_selector <= 1'b0;
                    regbank_enable <= reg_array_to_r_type_wb_enable;
                    adc_selector <= 0;
                    timer_selector <= 1;
                end else begin
                    regbank_enable <= reg_array_to_r_type_wb_enable;
                    alu_flags_mux_selector <= 1'b0;
                    adc_selector <= 0;
                    timer_selector <= 0;
                end
                flags_enable <= 1;
                memory_port_a_enable <= 0;
                flags_cmp_value <= 0;

            end

            S3_STORE_EXEX: begin
                pc_enable <= 1'b1;
                ir_enable <= 1'b0;
                pc_mux_sel <= 1'b0;
                alu_mux_selector <= 1'b0;
                store_selector_control <= 1'b1;
                regbank_enable <= 16'h0000;
                flags_enable <= 0;
                memory_port_a_enable <= 1;
                flags_cmp_value <= 0;
                alu_flags_mux_selector <= 1'b0;
                adc_selector <= 0;
                timer_selector <= 0;

            end

            S4_LOAD: begin
                pc_enable <= 1'b0;
                ir_enable <= 1'b0;
                pc_mux_sel <= 1'b0;
                alu_mux_selector <= 1'b0;
                store_selector_control <= 1'b1;
                regbank_enable <= 16'h0000;
                flags_enable <= 0;
                memory_port_a_enable <= 0;
                flags_cmp_value <= 0;
                alu_flags_mux_selector <= 1'b0;
                adc_selector <= 0;
                timer_selector <= 0;

            end

            S5_D_OUT_TO_REG: begin
                pc_enable <= 1'b1;
                ir_enable <= 1'b0;
                pc_mux_sel <= 1'b0;
                alu_mux_selector <= 1'b1;
                store_selector_control <= 1'b0;
                regbank_enable <= reg_to_load_memory_value_wb_enable;
                flags_enable <= 0;
                memory_port_a_enable <= 0;
                flags_cmp_value <= 0;
                alu_flags_mux_selector <= 1'b0;
                adc_selector <= 0;
                timer_selector <= 0;

            end

            S6_JUMP: begin
                ir_enable <= 1'b0;
                pc_mux_sel <= 1'b1;
                alu_mux_selector <= 1'b0;
                store_selector_control <= 1'b0;
                flags_enable <= 0;
                memory_port_a_enable <= 0;
                pc_enable <= 1'b1;
                alu_flags_mux_selector <= 1'b0;
                adc_selector <= 0;
                timer_selector <= 0;
                // if (instruction[15:8] === OP_JUMP_RELATIVE[11:4]) begin
                //     pc_enable <= 1'b1;
                //     regbank_enable <= 16'h0000;
                //     jump_offset <= {4'b0000, instruction[11:0]};
                //     offset_mux_sel <= 1'b0;

                $display("digity dog");
                // not equal
                if (instruction[15:8] === OP_JUMP_BZE[11:4]) begin
                    // check zero flag at bit 2
                    if (flags[FLAG_ZERO_INDEX] == 0) begin
                        pc_enable  <= 1'b1;  // branch taken
                        pc_mux_sel <= 1'b1;
                    end else begin
                        pc_mux_sel <= 1'b0;
                        pc_enable  <= 1'b1;  // branch not taken
                    end
                    regbank_enable <= 0;
                end else if (instruction[15:8] === OP_JUMP_BZN[11:4]) begin
                    // check zero flag at bit 2
                    if (flags[FLAG_ZERO_INDEX] == 1) begin
                        pc_enable  <= 1'b1;  // branch taken
                        pc_mux_sel <= 1'b1;
                    end else begin
                        pc_mux_sel <= 1'b0;
                        pc_enable  <= 1'b1;  // branch not taken
                    end
                    regbank_enable <= 0;
                end else if (instruction[15:8] === OP_BGT[11:4]) begin
                    // check if N = 1 and Z = 0
                    flags_cmp_value <= (flags >> instruction[7:4]) & 4'b0001;
                    if ((flags[FLAG_NEGATIVE_INDEX] == 1) && (flags[FLAG_ZERO_INDEX] == 0)) begin
                        pc_enable  <= 1'b1;  //branch taken
                        pc_mux_sel <= 1'b1;
                    end else begin
                        pc_mux_sel <= 1'b0;
                        pc_enable  <= 1'b1;  // branch not taken
                    end
                    regbank_enable <= 0;
                end else if (instruction[15:8] === OP_BGTE[11:4]) begin
                    // check if N = 1 or Z = 1.
                    if ((flags[FLAG_NEGATIVE_INDEX] == 1) || (flags[FLAG_ZERO_INDEX] == 1)) begin
                        pc_enable  <= 1'b1;  //branch taken
                        pc_mux_sel <= 1'b1;
                    end else begin
                        pc_mux_sel <= 1'b0;
                        pc_enable  <= 1'b1;  // branch not taken
                    end
                    regbank_enable <= 0;
                end else if (instruction[15:8] === OP_BLT[11:4]) begin
                    // check if N = 0 and Z = 0.
                    if ((flags[FLAG_NEGATIVE_INDEX] == 0) && (flags[FLAG_ZERO_INDEX] == 0)) begin
                        pc_enable  <= 1'b1;  //branch taken
                        pc_mux_sel <= 1'b1;
                    end else begin
                        pc_mux_sel <= 1'b0;
                        pc_enable  <= 1'b1;  // branch not taken
                    end
                    regbank_enable <= 0;
                end else if (instruction[15:8] === OP_BLTE[11:4]) begin
                    // check if Z = 1 or  (N = 0 and Z = 0)
                    if ((flags[FLAG_ZERO_INDEX] == 1) ||
                        ((flags[FLAG_NEGATIVE_INDEX] == 0) && (flags[FLAG_ZERO_INDEX] == 0))) begin
                        pc_enable  <= 1'b1;  //branch taken
                        pc_mux_sel <= 1'b1;
                    end else begin
                        pc_mux_sel <= 1'b0;
                        pc_enable  <= 1'b1;  // branch not taken
                    end
                    regbank_enable <= 0;
                end else if (instruction[15:8] === OP_BA[11:4]) begin
                    // check C = 0 and L = 0 and Z = 0.
                    if ((flags[FLAG_CARRY_INDEX] == 0) && (flags[FLAG_LOW_INDEX] == 0) 
                        && (flags[FLAG_ZERO_INDEX] == 0)) begin
                        pc_enable  <= 1'b1;  //branch taken
                        pc_mux_sel <= 1'b1;
                    end else begin
                        pc_mux_sel <= 1'b0;
                        pc_enable  <= 1'b1;  // branch not taken
                    end
                    regbank_enable <= 0;
                end else if (instruction[15:8] === OP_BAE[11:4]) begin
                    // check C = 0 and  L = 0.
                    if ((flags[FLAG_CARRY_INDEX] == 0) && (flags[FLAG_LOW_INDEX] == 0)) begin
                        pc_enable  <= 1'b1;  //branch taken
                        pc_mux_sel <= 1'b1;
                    end else begin
                        pc_mux_sel <= 1'b0;
                        pc_enable  <= 1'b1;  // branch not taken
                    end
                    regbank_enable <= 0;
                end else if (instruction[15:8] === OP_BB[11:4]) begin
                    // check C = 1 or L = 1.
                    if ((flags[FLAG_CARRY_INDEX] == 1) || (flags[FLAG_LOW_INDEX] == 1)) begin
                        pc_enable  <= 1'b1;  //branch taken
                        pc_mux_sel <= 1'b1;
                    end else begin
                        pc_mux_sel <= 1'b0;
                        pc_enable  <= 1'b1;  // branch not taken
                    end
                    regbank_enable <= 0;
                end else if (instruction[15:8] === OP_BBE[11:4]) begin
                    // check C = 1 or l = 1 or z = 1.
                    if ((flags[FLAG_CARRY_INDEX] == 1) || (flags[FLAG_LOW_INDEX] == 1)
                        || (flags[FLAG_ZERO_INDEX] == 1)) begin
                        pc_enable  <= 1'b1;  //branch taken
                        pc_mux_sel <= 1'b1;
                    end else begin
                        pc_mux_sel <= 1'b0;
                        pc_enable  <= 1'b1;  // branch not taken
                    end
                    regbank_enable <= 0;
                end else begin  // jump absolute
                    regbank_enable <= 0;
                    pc_mux_sel <= 1'b1;
                    pc_enable <= 1'b1;
                    flags_cmp_value <= 0;
                end
            end
        endcase
    end
endmodule
