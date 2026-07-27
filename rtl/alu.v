`include "defines.vh"

module alu (
    input  wire [31:0] src_a,      // operand A (rs1 or PC)
    input  wire [31:0] src_b,      // operand B (rs2 or sign-extended imm)
    input  wire [3:0]  alu_op,     // operation select

    output reg  [31:0] result,     // ALU output
    output wire        zero        // result == 0
);

    // Shift amount is always the lower 5 bits of src_b
    wire [4:0] shamt = src_b[4:0];

    always @(*) begin
        case (alu_op)
            `ALU_ADD  : result = src_a + src_b;
            `ALU_SUB  : result = src_a - src_b;
            `ALU_AND  : result = src_a & src_b;
            `ALU_OR   : result = src_a | src_b;
            `ALU_XOR  : result = src_a ^ src_b;
            `ALU_SLL  : result = src_a << shamt;
            `ALU_SRL  : result = src_a >> shamt;
            `ALU_SRA  : result = $signed(src_a) >>> shamt;
            `ALU_SLT  : result = ($signed(src_a) < $signed(src_b)) ? 32'h1 : 32'h0;
            `ALU_SLTU : result = (src_a < src_b)                   ? 32'h1 : 32'h0;
            `ALU_LUI  : result = src_b;              // pass immediate straight through
            `ALU_AUIPC: result = src_a + src_b;      // PC + upper-imm
            default   : result = 32'h0;
        endcase
    end

    assign zero = (result == 32'h0);

endmodule
