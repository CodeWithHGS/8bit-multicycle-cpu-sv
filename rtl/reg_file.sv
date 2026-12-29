module reg_file (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       reg_write,
    input  logic [1:0] rd_sel, //destination register select
    input  logic [1:0] rs_sel, //source register select
    input  logic [1:0] wr_addr, //write Address
    input  logic [7:0] write_data,
    output logic [7:0] port_a,
    output logic [7:0] port_b,
    output logic [7:0] r0,
    output logic [7:0] r1,
    output logic [7:0] r2,
    output logic [7:0] r3
);

    logic [7:0] regs [0:3];

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            regs[0] <= 8'h00;
            regs[1] <= 8'h00;
            regs[2] <= 8'h00;
            regs[3] <= 8'h00;
        end else if (reg_write) begin
            regs[wr_addr] <= write_data;
        end
    end

    assign port_a = regs[rd_sel];
    assign port_b = regs[rs_sel];

    assign r0 = regs[0];
    assign r1 = regs[1];
    assign r2 = regs[2];
    assign r3 = regs[3];

endmodule