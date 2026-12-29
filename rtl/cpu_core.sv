module cpu_core
    import cpu_pkg::*;
(
    input  logic        clk,
    input  logic        rst_n,

    // Instruction memory loader port (tie imem_we=0 to run default ROM program)
    input  logic        imem_we,
    input  logic [7:0]  imem_waddr,
    input  logic [15:0] imem_wdata,

    // Debug / status outputs
    output logic [7:0]  pc_dbg,
    output logic [15:0] instr_dbg,
    output logic [7:0]  r0_dbg,
    output logic [7:0]  r1_dbg,
    output logic [7:0]  r2_dbg,
    output logic [7:0]  r3_dbg,
    output logic [3:0]  flags_dbg,
    output fsm_state_t  state_dbg,
    output logic        halted
);

    // Internal datapath buses
    logic [7:0]  pc;
    logic [15:0] instr;
    opcode_t     opcode;
    logic [1:0]  rd_sel;
    logic [1:0]  rs_sel;
    logic [7:0]  imm;

    logic [7:0]  port_a, port_b;
    logic [7:0]  alu_result;
    logic        alu_z, alu_n, alu_c, alu_v;
    logic        flag_z, flag_c, flag_n, flag_v;
    logic [7:0]  mem_rdata;
    logic [7:0]  wb_data;

    // Inter-stage pipeline registers (breaks DECODE -> EXECUTE -> WB path with 0 extra cycles)
    logic [7:0]  alu_a_q, alu_b_q;
    logic [7:0]  alu_result_q;
    logic        alu_z_q, alu_n_q, alu_c_q, alu_v_q;

    // Control signals
    logic        ir_load, pc_inc, pc_load;
    logic        reg_write, mem_read, mem_write, flags_write;
    alu_op_t     alu_sel;
    wb_sel_t     wb_sel;

    // Instruction Decoder
    assign opcode = opcode_t'(instr[15:12]);
    assign rd_sel = instr[11:10];
    assign rs_sel = instr[9:8];
    assign imm    = instr[7:0];

    // Datapath pipeline registers
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            alu_a_q      <= 8'h00;
            alu_b_q      <= 8'h00;
            alu_result_q <= 8'h00;
            alu_z_q      <= 1'b0;
            alu_n_q      <= 1'b0;
            alu_c_q      <= 1'b0;
            alu_v_q      <= 1'b0;
        end else begin
            // Stage 1 (DECODE -> EXECUTE): isolate reg_file read mux from ALU
            alu_a_q      <= port_a;
            alu_b_q      <= port_b;
            // Stage 2 (EXECUTE -> WB): isolate ALU carry chain from WB mux & reg_file write
            alu_result_q <= alu_result;
            alu_z_q      <= alu_z;
            alu_n_q      <= alu_n;
            alu_c_q      <= alu_c;
            alu_v_q      <= alu_v;
        end
    end

    // Writeback 4:1 Multiplexer
    always_comb begin
        unique case (wb_sel)
            WB_ALU:  wb_data = alu_result_q;
            WB_IMM:  wb_data = imm;
            WB_MEM:  wb_data = mem_rdata;
            WB_ZERO: wb_data = 8'h00;
            default: wb_data = 8'h00;
        endcase
    end

    // Submodule Instantiations
    pc_8bit u_pc (
        .clk       (clk),
        .rst_n     (rst_n),
        .pc_inc    (pc_inc),
        .pc_load   (pc_load),
        .pc_target (imm),
        .pc_out    (pc)
    );

    prog_mem u_prog_mem (
        .clk        (clk),
        .rst_n      (rst_n),
        .pc         (pc),
        .ir_load    (ir_load),
        .imem_we    (imem_we),
        .imem_waddr (imem_waddr),
        .imem_wdata (imem_wdata),
        .instr      (instr)
    );

    control_unit u_ctrl (
        .clk         (clk),
        .rst_n       (rst_n),
        .opcode      (opcode),
        .flag_z      (flag_z),
        .ir_load     (ir_load),
        .pc_inc      (pc_inc),
        .pc_load     (pc_load),
        .reg_write   (reg_write),
        .mem_read    (mem_read),
        .mem_write   (mem_write),
        .alu_sel     (alu_sel),
        .flags_write (flags_write),
        .wb_sel      (wb_sel),
        .state_out   (state_dbg),
        .halted      (halted)
    );

    reg_file u_reg_file (
        .clk        (clk),
        .rst_n      (rst_n),
        .reg_write  (reg_write),
        .rd_sel     (rd_sel),
        .rs_sel     (rs_sel),
        .wr_addr    (rd_sel),
        .write_data (wb_data),
        .port_a     (port_a),
        .port_b     (port_b),
        .r0         (r0_dbg),
        .r1         (r1_dbg),
        .r2         (r2_dbg),
        .r3         (r3_dbg)
    );

    alu_8bit u_alu (
        .a       (alu_a_q),
        .b       (alu_b_q),
        .alu_sel (alu_sel),
        .result  (alu_result),
        .z       (alu_z),
        .n       (alu_n),
        .c       (alu_c),
        .v       (alu_v)
    );

    flags_reg u_flags (
        .clk         (clk),
        .rst_n       (rst_n),
        .flags_write (flags_write),
        .z_in        (alu_z_q),
        .c_in        (alu_c_q),
        .n_in        (alu_n_q),
        .v_in        (alu_v_q),
        .z           (flag_z),
        .c           (flag_c),
        .n           (flag_n),
        .v           (flag_v),
        .flags_out   (flags_dbg)
    );

    data_ram u_data_ram (
        .clk        (clk),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .addr       (imm),
        .write_data (port_a),
        .read_data  (mem_rdata)
    );

    assign pc_dbg    = pc;
    assign instr_dbg = instr;

endmodule