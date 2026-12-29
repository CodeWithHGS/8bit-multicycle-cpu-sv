module prog_mem (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [7:0]  pc,
    input  logic        ir_load,
    // External write port (for testbench & future APB loader)
    input  logic        imem_we,
    input  logic [7:0]  imem_waddr,
    input  logic [15:0] imem_wdata,
    output logic [15:0] instr
);

    logic [15:0] mem [0:255];

    initial begin
        for (int i = 0; i < 256; i = i + 1) begin
            mem[i] = 16'h0000;
        end
        // Default test program
        mem[0] = 16'h10FF; // LDI R0, 0xFF
        mem[1] = 16'h1402; // LDI R1, 0x02
        mem[2] = 16'h3100; // ADD R0, R1 -> R0 = 0x01, C = 1, V = 0
        mem[3] = 16'hF000; // HALT
    end

    always_ff @(posedge clk) begin
        if (imem_we) begin
            mem[imem_waddr] <= imem_wdata;
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            instr <= 16'h0000;
        end else if (ir_load) begin
            instr <= mem[pc];
        end
    end

endmodule