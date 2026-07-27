`ifndef DEFINES_VH
`define DEFINES_VH

// Instruction opcodes (bits [6:0])
`define OP_LUI       7'b0110111   // Load Upper Immediate
`define OP_AUIPC     7'b0010111   // Add Upper Immediate to PC
`define OP_JAL       7'b1101111   // Jump and Link
`define OP_JALR      7'b1100111   // Jump and Link Register
`define OP_BRANCH    7'b1100011   // Branch instructions (BEQ/BNE/BLT/BGE/BLTU/BGEU)
`define OP_LOAD      7'b0000011   // Load instructions (LB/LH/LW/LBU/LHU)
`define OP_STORE     7'b0100011   // Store instructions (SB/SH/SW)
`define OP_IMM       7'b0010011   // I-type ALU (ADDI/SLTI/etc.)
`define OP_REG       7'b0110011   // R-type ALU (ADD/SUB/etc.)
`define OP_SYSTEM    7'b1110011   // ECALL / EBREAK / CSR ops

// funct3 for branches
`define F3_BEQ       3'b000
`define F3_BNE       3'b001
`define F3_BLT       3'b100
`define F3_BGE       3'b101
`define F3_BLTU      3'b110
`define F3_BGEU      3'b111

// funct3 for loads
`define F3_LB        3'b000
`define F3_LH        3'b001
`define F3_LW        3'b010
`define F3_LBU       3'b100
`define F3_LHU       3'b101

// funct3 for stores
`define F3_SB        3'b000
`define F3_SH        3'b001
`define F3_SW        3'b010

// funct3 for I-type and R-type ALU
`define F3_ADD_SUB   3'b000   // ADD/SUB or ADDI
`define F3_SLL       3'b001   // SLL / SLLI
`define F3_SLT       3'b010   // SLT / SLTI
`define F3_SLTU      3'b011   // SLTU / SLTIU
`define F3_XOR       3'b100   // XOR / XORI
`define F3_SR        3'b101   // SRL/SRA / SRLI/SRAI
`define F3_OR        3'b110   // OR / ORI
`define F3_AND       3'b111   // AND / ANDI

// funct7 discriminator (bit 30 is the meaningful bit for SUB/SRA)
`define F7_NORMAL    7'b0000000
`define F7_ALT       7'b0100000   // SUB (instead of ADD), SRA (instead of SRL)

// ALU operation codes  (sent from alu_control → alu)
`define ALU_ADD      4'b0000
`define ALU_SUB      4'b0001
`define ALU_AND      4'b0010
`define ALU_OR       4'b0011
`define ALU_XOR      4'b0100
`define ALU_SLL      4'b0101
`define ALU_SRL      4'b0110
`define ALU_SRA      4'b0111
`define ALU_SLT      4'b1000   // signed less-than
`define ALU_SLTU     4'b1001   // unsigned less-than
`define ALU_LUI      4'b1010   // pass src_b through (for LUI)
`define ALU_AUIPC    4'b1011   // PC + imm  (actually done in ALU: src_a = PC)

// Write-back source select (MemToReg / WBSrc)
`define WB_ALU       2'b00   // write ALU result
`define WB_MEM       2'b01   // write data memory read value
`define WB_PC4       2'b10   // write PC+4  (for JAL / JALR)
`define WB_IMM       2'b11   // write upper-immediate directly (LUI)

// PC next source select
`define PC_PLUS4     2'b00   // normal sequential fetch
`define PC_BRANCH    2'b01   // branch target (conditional)
`define PC_JUMP      2'b10   // JAL / JALR target

// ALUOp to alu_control (2-bit hint from main control)
`define ALUOP_ADD    2'b00   // force ADD (loads, stores, AUIPC base)
`define ALUOP_BRANCH 2'b01   // subtraction for branch compare
`define ALUOP_RTYPE  2'b10   // look at funct3/funct7 (R-type & I-ALU)
`define ALUOP_LUI    2'b11   // pass immediate (LUI)

// Memory map boundaries (used in data_mem for MMIO decode)
`define DMEM_BASE    32'h0001_0000
`define DMEM_END     32'h0001_3FFF
`define UART_BASE    32'h1000_0000   // UART TX register
`define GPIO_BASE    32'h2000_0000   // GPIO output register

`endif // DEFINES_VH
