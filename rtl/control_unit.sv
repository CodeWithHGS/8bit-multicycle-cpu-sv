module control_unit
    import cpu_pkg::*;
(
    input  logic       clk,
    input  logic       rst_n,
    input  opcode_t    opcode,
    input  logic       flag_z,
    output logic       ir_load,
    output logic       pc_inc,
    output logic       pc_load,
    output logic       reg_write,
    output logic       mem_read,
    output logic       mem_write,
    output alu_op_t    alu_sel,
    output logic       flags_write,
    output wb_sel_t    wb_sel,
    output fsm_state_t state_out,
    output logic       halted
);

    fsm_state_t state, next_state;

    // 1) Sequential state register
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= ST_FETCH;
        end else begin
            state <= next_state;
        end
    end

    // 2) Combinational next-state & output decode
    always_comb begin
        // Safe defaults
        next_state  = ST_FETCH;
        ir_load     = 1'b0;
        pc_inc      = 1'b0;
        pc_load     = 1'b0;
        reg_write   = 1'b0;
        mem_read    = 1'b0;
        mem_write   = 1'b0;
        flags_write = 1'b0;
        wb_sel      = WB_ALU;
        alu_sel     = ALU_ADD;

        // Decode ALU operation from opcode
        unique case (opcode)
            OP_MOV:  alu_sel = ALU_PASS_B;
            OP_ADD:  alu_sel = ALU_ADD;
            OP_SUB:  alu_sel = ALU_SUB;
            OP_AND:  alu_sel = ALU_AND;
            OP_OR:   alu_sel = ALU_OR;
            OP_XOR:  alu_sel = ALU_XOR;
            OP_NOT:  alu_sel = ALU_NOT;
            OP_SHL:  alu_sel = ALU_SHL;
            OP_SHR:  alu_sel = ALU_SHR;
            default: alu_sel = ALU_ADD;
        endcase

        // State machine transitions & control signals
        unique case (state)
            ST_FETCH: begin
                ir_load    = 1'b1;
                pc_inc     = 1'b1;
                next_state = ST_DECODE;
            end

            ST_DECODE: begin
                if (opcode == OP_HALT) begin
                    next_state = ST_HALT;
                end else if (opcode == OP_NOP) begin
                    next_state = ST_FETCH;
                end else begin
                    next_state = ST_EXECUTE;
                end
            end

            ST_EXECUTE: begin
                if (opcode == OP_LOAD || opcode == OP_STORE) begin
                    next_state = ST_MEM;
                end else if (opcode == OP_JMP) begin
                    pc_load    = 1'b1;
                    next_state = ST_FETCH;
                end else if (opcode == OP_JZ) begin
                    pc_load    = flag_z;
                    next_state = ST_FETCH;
                end else begin
                    // LDI, MOV, ADD..SHR proceed to Writeback
                    next_state = ST_WB;
                end
            end

            ST_MEM: begin
                if (opcode == OP_LOAD) begin
                    // Synchronous RAM latches read_data on ST_MEM -> ST_WB clock edge
                    mem_read   = 1'b1;
                    next_state = ST_WB;
                end else if (opcode == OP_STORE) begin
                    mem_write  = 1'b1;
                    next_state = ST_FETCH;
                end else begin
                    next_state = ST_FETCH;
                end
            end

            ST_WB: begin
                reg_write  = 1'b1;
                next_state = ST_FETCH;

                if (opcode == OP_LDI) begin
                    wb_sel = WB_IMM;
                end else if (opcode == OP_LOAD) begin
                    wb_sel = WB_MEM;
                end else begin
                    wb_sel = WB_ALU;
                end

                // Only ALU operations (0x3..0xA) update Z/C/N/V flags
                if (opcode >= OP_ADD && opcode <= OP_SHR) begin
                    flags_write = 1'b1;
                end
            end

            ST_HALT: begin
                next_state = ST_HALT;
            end

            default: begin
                next_state = ST_FETCH;
            end
        endcase
    end

    assign state_out = state;
    assign halted    = (state == ST_HALT);

endmodule