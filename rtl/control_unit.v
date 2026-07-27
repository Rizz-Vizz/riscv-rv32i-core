`include "defines.vh"

module control_unit (
    input  wire [6:0]  opcode,

    output reg         reg_write,
    output reg         alu_src,
    output reg [1:0]   alu_op,
    output reg         mem_read,
    output reg         mem_write,
    output reg         branch,
    output reg         jump,
    output reg         jalr,
    output reg [1:0]   wb_sel,
    output reg         lui,
    output reg         auipc
);

    always @(*) begin
        // Safe defaults — avoids latches, keeps simulation clean
        reg_write = 1'b0;
        alu_src   = 1'b0;
        alu_op    = `ALUOP_ADD;
        mem_read  = 1'b0;
        mem_write = 1'b0;
        branch    = 1'b0;
        jump      = 1'b0;
        jalr      = 1'b0;
        wb_sel    = `WB_ALU;
        lui       = 1'b0;
        auipc     = 1'b0;

        case (opcode)
            `OP_REG : begin
                reg_write = 1'b1;
                alu_src   = 1'b0;          // second operand is rs2
                alu_op    = `ALUOP_RTYPE;
                wb_sel    = `WB_ALU;
            end

            `OP_IMM : begin
                reg_write = 1'b1;
                alu_src   = 1'b1;          // second operand is immediate
                alu_op    = `ALUOP_RTYPE;  // same decode logic, op_is_imm blocks SUB
                wb_sel    = `WB_ALU;
            end

            `OP_LOAD : begin
                reg_write = 1'b1;
                alu_src   = 1'b1;          // address = rs1 + imm
                alu_op    = `ALUOP_ADD;
                mem_read  = 1'b1;
                wb_sel    = `WB_MEM;
            end

            `OP_STORE : begin
                alu_src   = 1'b1;          // address = rs1 + imm
                alu_op    = `ALUOP_ADD;
                mem_write = 1'b1;
            end

            `OP_BRANCH : begin
                alu_src   = 1'b0;          // compare rs1 vs rs2
                alu_op    = `ALUOP_BRANCH;
                branch    = 1'b1;
            end

            `OP_JAL : begin
                reg_write = 1'b1;
                jump      = 1'b1;
                wb_sel    = `WB_PC4;
            end

            `OP_JALR : begin
                reg_write = 1'b1;
                alu_src   = 1'b1;          // target address needs imm
                alu_op    = `ALUOP_ADD;
                jump      = 1'b1;
                jalr      = 1'b1;
                wb_sel    = `WB_PC4;
            end

            `OP_LUI : begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = `ALUOP_LUI;
                wb_sel    = `WB_ALU;
                lui       = 1'b1;
            end

            `OP_AUIPC : begin
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_op    = `ALUOP_ADD;
                wb_sel    = `WB_ALU;
                auipc     = 1'b1;
            end

            `OP_SYSTEM : begin
                // No datapath side-effects from the main control for ECALL/EBREAK
            end

            default : begin
                // Illegal / unimplemented opcode — all signals stay at default
            end
        endcase
    end

endmodule
