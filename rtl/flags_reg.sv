module flags_reg (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       flags_write,
    input  logic       z_in,
    input  logic       c_in,
    input  logic       n_in,
    input  logic       v_in,
    output logic       z,
    output logic       c,
    output logic       n,
    output logic       v,
    output logic [3:0] flags_out
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            flags_out <= 4'b0000;
        end else if (flags_write) begin
            flags_out <= {v_in, n_in, c_in, z_in};
        end
    end

    assign z = flags_out[0];
    assign c = flags_out[1];
    assign n = flags_out[2];
    assign v = flags_out[3];

endmodule