`timescale 1ns / 1ps

module tb_alu;
    import cpu_pkg::*;

    logic [7:0] a, b;
    alu_op_t    alu_sel;
    logic [7:0] result;
    logic       z, n, c, v;

    int pass_cnt = 0;
    int fail_cnt = 0;

    // Instantiate Design Under Test (DUT)
    alu_8bit dut (
        .a       (a),
        .b       (b),
        .alu_sel (alu_sel),
        .result  (result),
        .z       (z),
        .n       (n),
        .c       (c),
        .v       (v)
    );

    // Self-checking helper task
    task automatic check_op(
        input string      name,
        input alu_op_t    op,
        input logic [7:0] in_a,
        input logic [7:0] in_b,
        input logic [7:0] exp_res,
        input logic       exp_z,
        input logic       exp_n,
        input logic       exp_c,
        input logic       exp_v
    );
        alu_sel = op;
        a       = in_a;
        b       = in_b;
        #10;            // Wait 10ns for combinational logic to settle

        if (result === exp_res && z === exp_z && n === exp_n && c === exp_c && v === exp_v) begin
            $display("[PASS] %-18s | A=%02h B=%02h -> RES=%02h (Z=%b N=%b C=%b V=%b)",
                     name, in_a, in_b, result, z, n, c, v);
            pass_cnt++;
        end else begin
            $error("[FAIL] %-18s | A=%02h B=%02h | Got RES=%02h ZNCV=%b%b%b%b | Exp RES=%02h ZNCV=%b%b%b%b",
                   name, in_a, in_b, result, z, n, c, v, exp_res, exp_z, exp_n, exp_c, exp_v);
            fail_cnt++;
        end
    endtask

    initial begin
        $display("Starting ALU Self-Checking Testbench");

        //        Name                 Op          A      B      ExpRes  Z  N  C  V
        check_op("ADD basic",          ALU_ADD,    8'h10, 8'h25, 8'h35,  0, 0, 0, 0);
        check_op("ADD carry (Logisim)",ALU_ADD,    8'hFF, 8'h02, 8'h01,  0, 0, 1, 0);
        check_op("ADD signed ovf",     ALU_ADD,    8'h7F, 8'h01, 8'h80,  0, 1, 0, 1);
        check_op("ADD zero + carry",   ALU_ADD,    8'h80, 8'h80, 8'h00,  1, 0, 1, 1);

        check_op("SUB basic (no brw)", ALU_SUB,    8'h10, 8'h05, 8'h0B,  0, 0, 1, 0);
        check_op("SUB zero",           ALU_SUB,    8'h55, 8'h55, 8'h00,  1, 0, 1, 0);
        check_op("SUB borrow",         ALU_SUB,    8'h03, 8'h05, 8'hFE,  0, 1, 0, 0);
        check_op("SUB signed ovf",     ALU_SUB,    8'h80, 8'h01, 8'h7F,  0, 0, 1, 1);

        check_op("AND",                ALU_AND,    8'hF0, 8'h3C, 8'h30,  0, 0, 0, 0);
        check_op("OR",                 ALU_OR,     8'hA0, 8'h05, 8'hA5,  0, 1, 0, 0);
        check_op("XOR zero",           ALU_XOR,    8'hAA, 8'hAA, 8'h00,  1, 0, 0, 0);
        check_op("NOT",                ALU_NOT,    8'h0F, 8'hXX, 8'hF0,  0, 1, 0, 0);
        check_op("SHL",                ALU_SHL,    8'h41, 8'h00, 8'h82,  0, 1, 0, 0);
        check_op("SHR",                ALU_SHR,    8'h82, 8'h00, 8'h41,  0, 0, 0, 0);
        check_op("PASS_B (MOV)",       ALU_PASS_B, 8'h11, 8'h99, 8'h99,  0, 1, 0, 0);

        $display("SUMMARY : %0d PASSED, %0d FAILED", pass_cnt, fail_cnt);
        $finish;
    end

endmodule