package cpu_pkg;

    // 16-bit Instruction Format:
    // [15:12] OPCODE | [11:10] RD_SEL | [9:8] RS_SEL | [7:0] IMM

    // 4-bit Opcodes (matches your Logisim CONTROL_UNIT decoder)
    typedef enum logic [3:0] {
        OP_NOP   = 4'h0,
        OP_LDI   = 4'h1, // RD <- IMM
        OP_MOV   = 4'h2, // RD <- RS (via ALU_PASS_B)
        OP_ADD   = 4'h3, // RD <- RD + RS
        OP_SUB   = 4'h4, // RD <- RD - RS
        OP_AND   = 4'h5, // RD <- RD & RS
        OP_OR    = 4'h6, // RD <- RD | RS
        OP_XOR   = 4'h7, // RD <- RD ^ RS
        OP_NOT   = 4'h8, // RD <- ~RD
        OP_SHL   = 4'h9, // RD <- RD << 1
        OP_SHR   = 4'hA, // RD <- RD >> 1
        OP_LOAD  = 4'hB, // RD <- RAM[IMM]
        OP_STORE = 4'hC, // RAM[IMM] <- RD
        OP_JMP   = 4'hD, // PC <- IMM
        OP_JZ    = 4'hE, // if (Z) PC <- IMM
        OP_HALT  = 4'hF  // Stay in ST_HALT until reset
    } opcode_t;

    // 4-bit ALU Select Codes (matches your Logisim ALU_8BIT mux)
    typedef enum logic [3:0] {
        ALU_ADD    = 4'h0,
        ALU_SUB    = 4'h1,
        ALU_AND    = 4'h2,
        ALU_OR     = 4'h3,
        ALU_XOR    = 4'h4,
        ALU_NOT    = 4'h5,
        ALU_SHL    = 4'h6,
        ALU_SHR    = 4'h7,
        ALU_PASS_B = 4'h8
    } alu_op_t;

    // 2-bit Writeback Mux Select (matches CPU_MAIN 4:1 mux)
    typedef enum logic [1:0] {
        WB_ALU  = 2'd0,
        WB_IMM  = 2'd1,
        WB_MEM  = 2'd2,
        WB_ZERO = 2'd3
    } wb_sel_t;

    // 6-State Multi-Cycle Control FSM (matches CONTROL_UNIT state register)
    typedef enum logic [2:0] {
        ST_FETCH   = 3'd0,
        ST_DECODE  = 3'd1,
        ST_EXECUTE = 3'd2,
        ST_MEM     = 3'd3,
        ST_WB      = 3'd4,
        ST_HALT    = 3'd5
    } fsm_state_t;

endpackage
