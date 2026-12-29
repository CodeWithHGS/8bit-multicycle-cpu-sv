module data_ram (
    input  logic       clk,
    input  logic       mem_read,
    input  logic       mem_write,
    input  logic [7:0] addr,
    input  logic [7:0] write_data,
    output logic [7:0] read_data
);

    logic [7:0] mem [0:255];

    initial begin
        for (int i = 0; i < 256; i = i + 1) begin
            mem[i] = 8'h00;
        end
    end

    always_ff @(posedge clk) begin
        if (mem_write) begin
            mem[addr] <= write_data;
        end
        if (mem_read) begin
            read_data <= mem[addr];
        end
    end

endmodule