`include "defines.vh"

module rv32i_core (
    input  wire        clk,
    input  wire        rst_n,           // active-low reset

    // Instruction memory interface (read-only)
    output wire [31:0] imem_addr,       // byte address (PC)
    input  wire [31:0] imem_rdata,      // instruction word

    // Data memory interface
    output wire [31:0] dmem_addr,       // effective byte address
    output wire [31:0] dmem_wdata,      // write data (byte-lane aligned)
    output wire [3:0]  dmem_byte_en,    // write byte enables
    output wire        dmem_we,         // write enable
    output wire        dmem_re,         // read enable
    input  wire [31:0] dmem_rdata       // raw 32-bit read data (not sign-extended)
);

    // -- PC --
    wire [31:0] pc;
    wire [31:0] pc_plus4;
    wire [31:0] pc_next;

    // -- Instruction decode --
    wire [6:0]  opcode;
    wire [4:0]  rs1_addr, rs2_addr, rd_addr;
    wire [2:0]  funct3;
    wire [6:0]  funct7;
    wire [31:0] imm_i, imm_s, imm_b, imm_u, imm_j;

    // -- Register file --
    wire [31:0] rs1_data, rs2_data;
    wire [31:0] rd_data;
    wire        reg_write;

    // -- Control signals --
    wire        alu_src;
    wire [1:0]  alu_op;
    wire        mem_read, mem_write;
    wire        branch, jump, jalr;
    wire [1:0]  wb_sel;
    wire        lui, auipc;

    // -- ALU --
    wire [3:0]  alu_ctrl;
    wire [31:0] alu_src_a;
    wire [31:0] alu_src_b;
    wire [31:0] alu_result;
    wire        alu_zero;
    wire        op_is_imm = (opcode == `OP_IMM);

    // -- Branch / jump --
    wire        branch_taken;
    wire [31:0] branch_target;
    wire [31:0] jump_target;

    // -- Load / store --
    wire [31:0] load_data;
    wire [31:0] store_data_aligned;
    wire [3:0]  byte_en;

    fetch_unit u_fetch (
        .clk        (clk),
        .rst_n      (rst_n),
        .pc_next    (pc_next),
        .pc         (pc),
        .pc_plus4   (pc_plus4)
    );

    assign imem_addr = pc;

    decode_unit u_decode (
        .instr      (imem_rdata),
        .opcode     (opcode),
        .rs1        (rs1_addr),
        .rs2        (rs2_addr),
        .rd         (rd_addr),
        .funct3     (funct3),
        .funct7     (funct7),
        .imm_i      (imm_i),
        .imm_s      (imm_s),
        .imm_b      (imm_b),
        .imm_u      (imm_u),
        .imm_j      (imm_j)
    );

    register_file u_regfile (
        .clk        (clk),
        .rst_n      (rst_n),
        .rs1_addr   (rs1_addr),
        .rs2_addr   (rs2_addr),
        .rs1_data   (rs1_data),
        .rs2_data   (rs2_data),
        .rd_addr    (rd_addr),
        .rd_data    (rd_data),
        .we         (reg_write)
    );

    control_unit u_ctrl (
        .opcode     (opcode),
        .reg_write  (reg_write),
        .alu_src    (alu_src),
        .alu_op     (alu_op),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .branch     (branch),
        .jump       (jump),
        .jalr       (jalr),
        .wb_sel     (wb_sel),
        .lui        (lui),
        .auipc      (auipc)
    );

    alu_control u_alu_ctrl (
        .alu_op     (alu_op),
        .funct3     (funct3),
        .funct7b5   (funct7[5]),
        .op_is_imm  (op_is_imm),
        .alu_ctrl   (alu_ctrl)
    );

    assign alu_src_a = auipc ? pc : rs1_data;

    // Immediate selection for src_b — pick the right format
    reg [31:0] imm_sel;
    always @(*) begin
        case (opcode)
            `OP_LOAD  : imm_sel = imm_i;
            `OP_IMM   : imm_sel = imm_i;
            `OP_JALR  : imm_sel = imm_i;
            `OP_STORE : imm_sel = imm_s;
            `OP_LUI   : imm_sel = imm_u;
            `OP_AUIPC : imm_sel = imm_u;
            default   : imm_sel = imm_i;  // branches/JAL don't use this path
        endcase
    end

    assign alu_src_b = alu_src ? imm_sel : rs2_data;

    alu u_alu (
        .src_a      (alu_src_a),
        .src_b      (alu_src_b),
        .alu_op     (alu_ctrl),
        .result     (alu_result),
        .zero       (alu_zero)
    );

    branch_unit u_branch (
        .rs1_data    (rs1_data),
        .rs2_data    (rs2_data),
        .funct3      (funct3),
        .branch_taken(branch_taken)
    );

    // Branch / jump target calculation
    assign branch_target = pc + imm_b;
    assign jump_target   = jalr ? ({alu_result[31:1], 1'b0})   // JALR: (rs1+imm) & ~1
                                : (pc + imm_j);                 // JAL: PC + offset

    // PC mux
    assign pc_next = (jump)                       ? jump_target   :
                     (branch && branch_taken)     ? branch_target :
                                                    pc_plus4;

    load_store_unit u_lsu (
        .addr        (alu_result),
        .funct3      (funct3),
        .mem_write   (mem_write),
        .mem_read    (mem_read),
        .rs2_data    (rs2_data),
        .store_data  (store_data_aligned),
        .byte_en     (byte_en),
        .raw_rdata   (dmem_rdata),
        .load_data   (load_data)
    );

    // Data memory port outputs
    assign dmem_addr    = alu_result;
    assign dmem_wdata   = store_data_aligned;
    assign dmem_byte_en = byte_en;
    assign dmem_we      = mem_write;
    assign dmem_re      = mem_read;

    assign rd_data = (wb_sel == `WB_MEM) ? load_data   :
                     (wb_sel == `WB_PC4) ? pc_plus4     :
                                           alu_result;  // WB_ALU (includes LUI/AUIPC)

endmodule
