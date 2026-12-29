module alu_8bit
    import cpu_pkg::*;
(
    input  logic [7:0] a,
    input  logic [7:0] b,
    input  alu_op_t    alu_sel,
    output logic [7:0] result,
    output logic       z, // Zero
    output logic       n, // Negative (MSB)
    output logic       c, // Carry (ADD) / Not-Borrow (SUB)
    output logic       v  // Signed Overflow
);

    logic [8:0] add_ext;
    logic [8:0] sub_ext;

    always_comb begin
        // Default assignments
        add_ext = {1'b0, a} + {1'b0, b};         //bit extention to 9-bit
        sub_ext = {1'b0, a} + {1'b0, ~b} + 9'd1; //bit extention to 9-bit

        result = 8'h00;
        c      = 1'b0;
        v      = 1'b0;

        unique case (alu_sel)
            ALU_ADD: begin
                result = add_ext[7:0];
                c      = add_ext[8];
                v      = (a[7] == b[7]) && (result[7] != a[7]);
            end

            ALU_SUB: begin
                result = sub_ext[7:0];
                c      = sub_ext[8]; // 1 = no borrow (a >= b), 0 = borrow
                v      = (a[7] != b[7]) && (result[7] != a[7]);
            end

            ALU_AND:    result = a & b;
            ALU_OR:     result = a | b;
            ALU_XOR:    result = a ^ b;
            ALU_NOT:    result = ~a;
            ALU_SHL:    result = a << 1;
            ALU_SHR:    result = a >> 1;
            ALU_PASS_B: result = b;

            default:    result = 8'h00;
        endcase

        z = (result == 8'h00);
        n = result[7];
    end

endmodule
