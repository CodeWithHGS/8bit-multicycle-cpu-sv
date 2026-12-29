module pc_8bit (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       pc_inc,
    input  logic       pc_load,
    input  logic [7:0] pc_target,
    output logic [7:0] pc_out
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc_out <= 8'h00;
        end else if (pc_load) begin
            pc_out <= pc_target;
        end else if (pc_inc) begin
            pc_out <= pc_out + 8'd1;
        end
    end

endmodule