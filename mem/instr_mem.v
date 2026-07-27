module instr_mem #(
    parameter MEM_DEPTH    = 4096,                     // number of 32-bit words (= 16 KB)
    parameter HEX_FILE     = "firmware.hex",           // override in testbench
    parameter INIT_TO_ZERO = 1                         // 1 = fill unused entries with NOP
) (
    input  wire        clk,
    input  wire [31:0] addr,      // byte address (PC)
    output wire [31:0] rdata      // instruction word
);

    reg [31:0] mem [0:MEM_DEPTH-1];

    integer i;
    initial begin
        if (INIT_TO_ZERO) begin
            for (i = 0; i < MEM_DEPTH; i = i + 1)
                mem[i] = 32'h0000_0013;  // ADDI x0, x0, 0  (canonical NOP)
        end
        $readmemh(HEX_FILE, mem);
    end

    // Word address = byte address >> 2
    assign rdata = mem[addr[13:2]];

endmodule
