`include "defines.vh"

module alu_control (
    input  wire [1:0]  alu_op,     // coarse hint from main control
    input  wire [2:0]  funct3,     // instruction [14:12]
    input  wire        funct7b5,   // instruction[30]  (SUB/SRA discriminator)
    input  wire        op_is_imm,  // high when opcode is OP_IMM (no funct7 for shifts)

    output reg  [3:0]  alu_ctrl    // operation select sent to ALU
);

    always @(*) begin
        case (alu_op)
            `ALUOP_ADD : alu_ctrl = `ALU_ADD;

            `ALUOP_BRANCH : alu_ctrl = `ALU_SUB;

            `ALUOP_LUI : alu_ctrl = `ALU_LUI;

            `ALUOP_RTYPE : begin
                case (funct3)
                    `F3_ADD_SUB : begin
                        // For R-type: funct7[5]=1 → SUB, else ADD
                        // For I-type (ADDI): always ADD regardless of bit 30
                        if (funct7b5 && !op_is_imm)
                            alu_ctrl = `ALU_SUB;
                        else
                            alu_ctrl = `ALU_ADD;
                    end
                    `F3_SLL  : alu_ctrl = `ALU_SLL;
                    `F3_SLT  : alu_ctrl = `ALU_SLT;
                    `F3_SLTU : alu_ctrl = `ALU_SLTU;
                    `F3_XOR  : alu_ctrl = `ALU_XOR;
                    `F3_SR   : begin
                        // funct7[5]=1 → SRA (arithmetic), else SRL (logical)
                        if (funct7b5)
                            alu_ctrl = `ALU_SRA;
                        else
                            alu_ctrl = `ALU_SRL;
                    end
                    `F3_OR  : alu_ctrl = `ALU_OR;
                    `F3_AND : alu_ctrl = `ALU_AND;
                    default : alu_ctrl = `ALU_ADD;
                endcase
            end

            default : alu_ctrl = `ALU_ADD;
        endcase
    end

endmodule
