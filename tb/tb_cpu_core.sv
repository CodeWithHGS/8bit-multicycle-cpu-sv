`timescale 1ns / 1ps

module tb_cpu_core;
    import cpu_pkg::*;

    logic        clk = 1'b0;
    logic        rst_n = 1'b0;
    logic        imem_we    = 1'b0;
    logic [7:0]  imem_waddr = 8'h00;
    logic [15:0] imem_wdata = 16'h0000;

    logic [7:0]  pc_dbg;
    logic [15:0] instr_dbg;
    logic [7:0]  r0_dbg, r1_dbg, r2_dbg, r3_dbg;
    logic [3:0]  flags_dbg;
    fsm_state_t  state_dbg;
    logic        halted;

    int pass_cnt = 0;
    int fail_cnt = 0;

    // 100 MHz clock (10 ns period)
    always #5 clk = ~clk;

    cpu_core dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .imem_we    (imem_we),
        .imem_waddr (imem_waddr),
        .imem_wdata (imem_wdata),
        .pc_dbg     (pc_dbg),
        .instr_dbg  (instr_dbg),
        .r0_dbg     (r0_dbg),
        .r1_dbg     (r1_dbg),
        .r2_dbg     (r2_dbg),
        .r3_dbg     (r3_dbg),
        .flags_dbg  (flags_dbg),
        .state_dbg  (state_dbg),
        .halted     (halted)
    );

    logic       prev_halted;
    logic [7:0] prev_pc;

    always @(posedge clk) begin
        if (!rst_n) begin
            prev_halted <= 1'b0;
            prev_pc     <= 8'h00;
        end else begin
            // 1) FSM must never hit illegal states (6, 7, or X)
            assert ((^state_dbg !== 1'bx) && (state_dbg <= ST_HALT))
            else begin
                $error("[ASSERT FAIL] Illegal FSM state: %0b", state_dbg);
                fail_cnt++;
            end

            // 2) Once halted, CPU must remain halted with PC frozen
            if (prev_halted) begin
                assert (halted && (pc_dbg === prev_pc))
                else begin
                    $error("[ASSERT FAIL] CPU changed state/PC after HALT! PC=%02h Prev=%02h", pc_dbg, prev_pc);
                    fail_cnt++;
                end
            end

            prev_halted <= halted;
            prev_pc     <= pc_dbg;
        end
    end


    // Helper Functions & Tasks
    function automatic logic [15:0] enc(
        input opcode_t    op,
        input logic [1:0] rd,
        input logic [1:0] rs,
        input logic [7:0] imm
    );
        return {op, rd, rs, imm};
    endfunction

    task automatic hold_reset();
        @(negedge clk);
        rst_n = 1'b0;
        repeat (2) @(posedge clk);
    endtask

    task automatic load_word(input logic [7:0] addr, input logic [15:0] word);
        @(negedge clk);
        imem_we    = 1'b1;
        imem_waddr = addr;
        imem_wdata = word;
        @(posedge clk);
        #1;
        imem_we    = 1'b0;
    endtask

    task automatic run_until_halt(input int max_cycles);
        int cyc = 0;
        @(negedge clk);
        rst_n = 1'b1;
        while (!halted && cyc < max_cycles) begin
            @(posedge clk);
            #1;
            cyc++;
        end
        // Stay 2 extra cycles in ST_HALT to exercise the HALT-freeze assertion
        repeat (2) @(posedge clk);
        #1;
    endtask

    task automatic check_state(
        input string      test_name,
        input logic [7:0] exp_r0,
        input logic [7:0] exp_r1,
        input logic [7:0] exp_r2,
        input logic [7:0] exp_r3,
        input logic [3:0] exp_flags
    );
        if (halted && r0_dbg === exp_r0 && r1_dbg === exp_r1 &&
            r2_dbg === exp_r2 && r3_dbg === exp_r3 && flags_dbg === exp_flags) begin
            $display("[PASS] %-30s | R0=%02h R1=%02h R2=%02h R3=%02h | Flags(VNCZ)=%04b",
                     test_name, r0_dbg, r1_dbg, r2_dbg, r3_dbg, flags_dbg);
            pass_cnt++;
        end else begin
            $error("[FAIL] %-30s | Got R=%02h,%02h,%02h,%02h F=%04b halted=%b | Exp R=%02h,%02h,%02h,%02h F=%04b",
                   test_name, r0_dbg, r1_dbg, r2_dbg, r3_dbg, flags_dbg, halted,
                   exp_r0, exp_r1, exp_r2, exp_r3, exp_flags);
            fail_cnt++;
        end
    endtask

    // Main Verification Sequence
    initial begin
        int       i;
        int       rand_pass = 0;
        logic [7:0] ra, rb, exp_res;
        logic [8:0] tmp9;
        logic       exp_c, exp_v, exp_z, exp_n;
        opcode_t    rop;
        int         op_idx;


        // TEST 1: NOP, LDI, MOV, ADD, SUB, AND, OR, XOR, NOT, SHL, SHR, HALT
        hold_reset();
        load_word(8'd0,  enc(OP_NOP,  2'd0, 2'd0, 8'h00));
        load_word(8'd1,  enc(OP_LDI,  2'd0, 2'd0, 8'h7F)); // R0 = 7F
        load_word(8'd2,  enc(OP_LDI,  2'd1, 2'd0, 8'h01)); // R1 = 01
        load_word(8'd3,  enc(OP_ADD,  2'd0, 2'd1, 8'h00)); // R0 = 80
        load_word(8'd4,  enc(OP_MOV,  2'd2, 2'd0, 8'h00)); // R2 = 80
        load_word(8'd5,  enc(OP_SUB,  2'd2, 2'd1, 8'h00)); // R2 = 7F
        load_word(8'd6,  enc(OP_LDI,  2'd3, 2'd0, 8'hF0)); // R3 = F0
        load_word(8'd7,  enc(OP_AND,  2'd2, 2'd3, 8'h00)); // R2 = 70
        load_word(8'd8,  enc(OP_OR,   2'd2, 2'd1, 8'h00)); // R2 = 71
        load_word(8'd9,  enc(OP_XOR,  2'd2, 2'd3, 8'h00)); // R2 = 81
        load_word(8'd10, enc(OP_NOT,  2'd2, 2'd0, 8'h00)); // R2 = 7E
        load_word(8'd11, enc(OP_SHL,  2'd2, 2'd0, 8'h00)); // R2 = FC
        load_word(8'd12, enc(OP_SHR,  2'd2, 2'd0, 8'h00)); // R2 = 7E, F=0000
        load_word(8'd13, enc(OP_HALT, 2'd0, 2'd0, 8'h00));
        run_until_halt(100);
        check_state("Test 1: ALU/MOV/Shift/NOP", 8'h80, 8'h01, 8'h7E, 8'hF0, 4'b0000);

        // TEST 2A: ADD Carry + Signed Overflow + Zero (0x80 + 0x80 = 0x00)
        hold_reset();
        load_word(8'd0, enc(OP_LDI,  2'd0, 2'd0, 8'h80));
        load_word(8'd1, enc(OP_LDI,  2'd1, 2'd0, 8'h80));
        load_word(8'd2, enc(OP_ADD,  2'd0, 2'd1, 8'h00));
        load_word(8'd3, enc(OP_HALT, 2'd0, 2'd0, 8'h00));
        run_until_halt(50);
        check_state("Test 2A: ADD OVF+Carry+Zero", 8'h00, 8'h80, 8'h00, 8'h00, 4'b1011);

        // TEST 2B: SUB Borrow + Negative (0x03 - 0x05 = 0xFE)
        hold_reset();
        load_word(8'd0, enc(OP_LDI,  2'd0, 2'd0, 8'h03));
        load_word(8'd1, enc(OP_LDI,  2'd1, 2'd0, 8'h05));
        load_word(8'd2, enc(OP_SUB,  2'd0, 2'd1, 8'h00));
        load_word(8'd3, enc(OP_HALT, 2'd0, 2'd0, 8'h00));
        run_until_halt(50);
        check_state("Test 2B: SUB Borrow+Neg", 8'hFE, 8'h05, 8'h00, 8'h00, 4'b0100);

        // TEST 3: Synchronous Data RAM STORE & LOAD
        hold_reset();
        load_word(8'd0, enc(OP_LDI,   2'd0, 2'd0, 8'hA5));
        load_word(8'd1, enc(OP_LDI,   2'd1, 2'd0, 8'h3C));
        load_word(8'd2, enc(OP_STORE, 2'd0, 2'd0, 8'h10)); // RAM[0x10] = A5
        load_word(8'd3, enc(OP_STORE, 2'd1, 2'd0, 8'h20)); // RAM[0x20] = 3C
        load_word(8'd4, enc(OP_LOAD,  2'd2, 2'd0, 8'h10)); // R2 = A5
        load_word(8'd5, enc(OP_LOAD,  2'd3, 2'd0, 8'h20)); // R3 = 3C
        load_word(8'd6, enc(OP_XOR,   2'd2, 2'd3, 8'h00)); // R2 = 99 (N=1)
        load_word(8'd7, enc(OP_HALT,  2'd0, 2'd0, 8'h00));
        run_until_halt(80);
        check_state("Test 3: RAM STORE & LOAD", 8'hA5, 8'h3C, 8'h99, 8'h3C, 4'b0100);

        // TEST 4: Loop Program (Sum 5+4+3+2+1 = 15 = 0x0F using JZ & JMP)
        hold_reset();
        load_word(8'd0, enc(OP_LDI,   2'd0, 2'd0, 8'h00)); // R0 = sum = 0
        load_word(8'd1, enc(OP_LDI,   2'd1, 2'd0, 8'h05)); // R1 = cnt = 5
        load_word(8'd2, enc(OP_LDI,   2'd2, 2'd0, 8'h01)); // R2 = dec = 1
        load_word(8'd3, enc(OP_ADD,   2'd0, 2'd1, 8'h00)); // loop: R0 += R1
        load_word(8'd4, enc(OP_SUB,   2'd1, 2'd2, 8'h00)); // R1 -= 1 (sets Z)
        load_word(8'd5, enc(OP_JZ,    2'd0, 2'd0, 8'h07)); // if Z==1 goto 7
        load_word(8'd6, enc(OP_JMP,   2'd0, 2'd0, 8'h03)); // goto loop (3)
        load_word(8'd7, enc(OP_STORE, 2'd0, 2'd0, 8'h40)); // RAM[0x40] = 0x0F
        load_word(8'd8, enc(OP_LOAD,  2'd3, 2'd0, 8'h40)); // R3 = 0x0F
        load_word(8'd9, enc(OP_HALT,  2'd0, 2'd0, 8'h00));
        run_until_halt(200);
        check_state("Test 4: Loop Sum(1..5) JZ/JMP", 8'h0F, 8'h00, 8'h01, 8'h0F, 4'b0011);

        // TEST 5: 100 Randomized ALU Programs vs Golden Reference Model
        for (i = 0; i < 100; i = i + 1) begin
            op_idx = $urandom_range(0, 7);
            rop    = opcode_t'(4'h3 + op_idx[3:0]); // OP_ADD .. OP_SHR
            ra     = $urandom_range(0, 255);
            rb     = $urandom_range(0, 255);

            hold_reset();
            load_word(8'd0, enc(OP_LDI,  2'd0, 2'd0, ra));
            load_word(8'd1, enc(OP_LDI,  2'd1, 2'd0, rb));
            load_word(8'd2, enc(rop,     2'd0, 2'd1, 8'h00));
            load_word(8'd3, enc(OP_HALT, 2'd0, 2'd0, 8'h00));
            run_until_halt(40);

            // Golden model calculation
            exp_c = 1'b0;
            exp_v = 1'b0;
            case (rop)
                OP_ADD: begin
                    tmp9    = {1'b0, ra} + {1'b0, rb};
                    exp_res = tmp9[7:0];
                    exp_c   = tmp9[8];
                    exp_v   = (ra[7] == rb[7]) && (exp_res[7] != ra[7]);
                end
                OP_SUB: begin
                    tmp9    = {1'b0, ra} + {1'b0, ~rb} + 9'd1;
                    exp_res = tmp9[7:0];
                    exp_c   = tmp9[8];
                    exp_v   = (ra[7] != rb[7]) && (exp_res[7] != ra[7]);
                end
                OP_AND:  exp_res = ra & rb;
                OP_OR:   exp_res = ra | rb;
                OP_XOR:  exp_res = ra ^ rb;
                OP_NOT:  exp_res = ~ra;
                OP_SHL:  exp_res = ra << 1;
                OP_SHR:  exp_res = ra >> 1;
                default: exp_res = 8'h00;
            endcase
            exp_z = (exp_res == 8'h00);
            exp_n = exp_res[7];

            if (halted && r0_dbg === exp_res && flags_dbg === {exp_v, exp_n, exp_c, exp_z}) begin
                rand_pass++;
                pass_cnt++;
            end else begin
                $error("[FAIL] Rand #%0d (%s A=%02h B=%02h) | Got R0=%02h F=%04b | Exp R0=%02h F=%04b",
                       i, rop.name(), ra, rb, r0_dbg, flags_dbg, exp_res, {exp_v, exp_n, exp_c, exp_z});
                fail_cnt++;
            end
        end

        $display("FINAL SUMMARY: %0d PASSED, %0d FAILED", pass_cnt, fail_cnt);

    end

endmodule