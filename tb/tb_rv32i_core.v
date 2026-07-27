`timescale 1ns/1ps
`include "../rtl/defines.vh"

module tb_rv32i_core;

    // DUT signals
    reg         clk, rst_n;

    wire [31:0] imem_addr;
    reg  [31:0] imem_rdata;

    wire [31:0] dmem_addr;
    wire [31:0] dmem_wdata;
    wire [3:0]  dmem_byte_en;
    wire        dmem_we;
    wire        dmem_re;
    reg  [31:0] dmem_rdata;

    // Internal test memory arrays
    reg [31:0] imem [0:4095];   // 16 KB instruction ROM
    reg [31:0] dmem [0:4095];   // 16 KB data RAM

    integer i, passed, failed;

    // DUT instantiation
    rv32i_core dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .imem_addr    (imem_addr),
        .imem_rdata   (imem_rdata),
        .dmem_addr    (dmem_addr),
        .dmem_wdata   (dmem_wdata),
        .dmem_byte_en (dmem_byte_en),
        .dmem_we      (dmem_we),
        .dmem_re      (dmem_re),
        .dmem_rdata   (dmem_rdata)
    );

    // Clock
    always #5 clk = ~clk;

    // Combinational instruction memory read
    always @(*) imem_rdata = imem[imem_addr[13:2]];

    // Synchronous data memory
    always @(posedge clk) begin
        if (dmem_we && (dmem_addr >= `DMEM_BASE) && (dmem_addr <= `DMEM_END)) begin
            if (dmem_byte_en[0]) dmem[(dmem_addr - `DMEM_BASE) >> 2][7:0]   <= dmem_wdata[7:0];
            if (dmem_byte_en[1]) dmem[(dmem_addr - `DMEM_BASE) >> 2][15:8]  <= dmem_wdata[15:8];
            if (dmem_byte_en[2]) dmem[(dmem_addr - `DMEM_BASE) >> 2][23:16] <= dmem_wdata[23:16];
            if (dmem_byte_en[3]) dmem[(dmem_addr - `DMEM_BASE) >> 2][31:24] <= dmem_wdata[31:24];
        end
    end
    always @(*) begin
        if (dmem_re && (dmem_addr >= `DMEM_BASE) && (dmem_addr <= `DMEM_END))
            dmem_rdata = dmem[(dmem_addr - `DMEM_BASE) >> 2];
        else
            dmem_rdata = 32'h0;
    end

    // Helper task: reset CPU and clear memories
    task do_reset;
        begin
            rst_n = 0;
            for (i = 0; i < 4096; i = i + 1) begin
                imem[i] = 32'h0000_0013;  // NOP
                dmem[i] = 32'h0;
            end
            repeat(3) @(posedge clk);
            @(negedge clk);
            rst_n = 1;
        end
    endtask

    // Helper task: run N cycles then check a register via $display
    // (In this testbench we check via the imem/dmem side; for register read
    //  we use the store-to-memory then load technique to keep it black-box.)
    task run_cycles;
        input integer n;
        begin : LOOP
            integer k;
            for (k = 0; k < n; k = k + 1)
                @(posedge clk);
        end
    endtask

    task check_dmem;
        input integer id;
        input [31:0] word_addr;   // word index in dmem array
        input [31:0] expected;
        begin
            #1;
            if (dmem[word_addr] !== expected) begin
                $display("FAIL  prog%0d  dmem[%0d]=%h  expected=%h",
                          id, word_addr, dmem[word_addr], expected);
                failed = failed + 1;
            end else begin
                $display("PASS  prog%0d  dmem[%0d]=%h", id, word_addr, dmem[word_addr]);
                passed = passed + 1;
            end
        end
    endtask

    // MAIN TEST SEQUENCE
    initial begin
        $monitor("Time=%0t clk=%b rst_n=%b pc=%h instr=%h reg_we=%b rd=%d wdata=%h branch=%b dmem_we=%b dmem_addr=%h",
                 $time, clk, rst_n, dut.pc, imem_rdata, dut.reg_write, dut.rd_addr, dut.rd_data, dut.branch_taken, dmem_we, dmem_addr);

        clk = 0; rst_n = 0; passed = 0; failed = 0;
        $dumpfile("waves.vcd");
        $dumpvars(0, tb_rv32i_core);

        $display("\n=== rv32i_core Integration Testbench ===");

        // Program 1: ALU smoke test
        //   addi x1, x0, 10       # x1 = 10
        //   addi x2, x0, 20       # x2 = 20
        //   add  x3, x1, x2       # x3 = 30
        //   sub  x4, x2, x1       # x4 = 10
        //   and  x5, x3, x4       # x5 = 10 & 30 = 10
        //   or   x6, x3, x4       # x6 = 30 | 10 = 30
        //   xor  x7, x3, x4       # x7 = 30 ^ 10 = 20
        //   sw   x3, 0(x0)        # dmem[0x10000] = 30  (base 0x10000 loaded in x8)
        //   sw   x4, 4(x0)        # dmem[0x10001] = 10
        do_reset;
        $display("\n--- Program 1: ALU smoke test ---");

        // addi x1, x0, 10   -> 0x00A00093
        imem[0] = 32'h00A00093;
        // addi x2, x0, 20   -> 0x01400113
        imem[1] = 32'h01400113;
        // add  x3, x1, x2   -> 0x002081B3
        imem[2] = 32'h002081B3;
        // sub  x4, x2, x1   -> 0x40110233
        imem[3] = 32'h40110233;
        // and  x5, x3, x4   -> 0x0041F2B3
        imem[4] = 32'h0041F2B3;
        // or   x6, x3, x4   -> 0x00419333
        imem[5] = 32'h00419333;
        // xor  x7, x3, x4   -> 0x00418 3B3
        imem[6] = 32'h004183B3;
        // lui  x8, 0x10     -> loads 0x10000 into x8 (0x00010437)
        imem[7] = 32'h00010437;
        // sw   x3, 0(x8)    -> store x3 (=30) to addr 0x10000
        //   sw  rs2, imm(rs1): opcode=0100011, funct3=010, rs1=x8=01000, rs2=x3=00011, imm=0
        //   0000000_00011_01000_010_00000_0100011 = 0x00342023
        imem[8] = 32'h00342023;
        // sw   x4, 4(x8)    -> store x4 (=10) to addr 0x10004
        //   0000000_00100_01000_010_00100_0100011 = 0x00442223
        imem[9] = 32'h00442223;
        // loop: jal x0, 0    -> infinite loop (halt)
        //   0x0000006F
        imem[10] = 32'h0000006F;

        run_cycles(20);
        check_dmem(1, 0, 32'd30);  // dmem[0] should be 30
        check_dmem(1, 1, 32'd10);  // dmem[1] should be 10

        // Program 2: Load/Store round-trip
        //   Store 0xDEAD_C0DE to RAM, load it back as word and byte
        do_reset;
        $display("\n--- Program 2: Load/Store round-trip ---");

        // lui  x1, 0xDEADC   -> x1 = 0xDEADC000  (0xDEADC0B7)
        imem[0] = 32'hDEADC0B7;
        // addi x1, x1, 0x0DE -> x1 = 0xDEADC0DE  (0x0DE08093... let me use ori)
        // ori  x1, x1, 0x0DE  -> 0x0DE0E093
        imem[1] = 32'h0DE0E093;
        // lui  x2, 0x10       -> x2 = 0x10000
        imem[2] = 32'h00010137;
        // sw   x1, 0(x2)      -> store 0xDEADC0DE to 0x10000
        // sw rs2, imm(rs1): rs1=x2=00010, rs2=x1=00001, imm=0
        // 0000000_00001_00010_010_00000_0100011 = 0x00112023
        imem[3] = 32'h00112023;
        // lw   x3, 0(x2)      -> x3 = mem[0x10000]
        // lw rd, imm(rs1): rd=x3=00011, rs1=x2=00010, imm=0, funct3=010
        // 000000000000_00010_010_00011_0000011 = 0x00012183
        imem[4] = 32'h00012183;
        // sw   x3, 4(x2)      -> store loaded value to 0x10004
        // 0000000_00011_00010_010_00100_0100011 = 0x00312223
        imem[5] = 32'h00312223;
        // halt
        imem[6] = 32'h0000006F;

        run_cycles(20);
        // dmem word 0 and word 1 should both be 0xDEADC0DE (after ori correction)
        // Note: ori with 0x0DE on 0xDEADC000:
        //   0xDEADC000 | 0x0DE = 0xDEADC0DE
        check_dmem(2, 0, 32'hDEADC0DE);
        check_dmem(2, 1, 32'hDEADC0DE);

        // Program 3: Fibonacci fib(10) = 55
        //   x1 = 0  (fib[n-2])
        //   x2 = 1  (fib[n-1])
        //   x3 = loop counter = 8  (we start from fib[2], need 8 more)
        //   loop:
        //     x4 = x1 + x2
        //     x1 = x2
        //     x2 = x4
        //     x3 = x3 - 1
        //     bne x3, x0, loop
        //   sw x2, 0(x8)      (x8 = 0x10000)
        do_reset;
        $display("\n--- Program 3: Fibonacci fib(10)=55 ---");

        // addi x1, x0, 0   (x1=0)       0x00000093
        imem[0] = 32'h00000093;
        // addi x2, x0, 1   (x2=1)       0x00100113
        imem[1] = 32'h00100113;
        // addi x3, x0, 9   (x3=9)       0x00900193
        imem[2] = 32'h00900193;
        // lui  x8, 0x10                 0x00010437
        imem[3] = 32'h00010437;
        // -- loop top at PC=0x10 (word index 4) --
        // add  x4, x1, x2  (x4=x1+x2)  0x00208233
        imem[4] = 32'h00208233;
        // add  x1, x0, x2  (x1=x2)     0x00000073 -- no, use addi x1,x2,0
        // addi x1, x2, 0               0x00010093
        imem[5] = 32'h00010093;
        // add  x2, x0, x4  (x2=x4)     0x00020113
        imem[6] = 32'h00020113;
        // addi x3, x3, -1              0xFFF18193
        imem[7] = 32'hFFF18193;
        // bne  x3, x0, -16  (back to word 4, offset = 4-8 = -4 words = -16 bytes)
        //   B-type: imm=-16=0xFFFF_FFF0, bits: imm[12|10:5]=1111111, imm[4:1|11]=1000 1
        //   rs1=x3=00011, rs2=x0=00000, funct3=001
        //   Encoding: 1111111_00000_00011_001_0001_1_1100011
        //   Let me compute: offset -16 in B-format:
        //   -16 = 0xFFFFFFF0, imm[12:1] = 111111111000
        //   imm[12]=1 imm[11]=1 imm[10:5]=111111 imm[4:1]=1000
        //   inst[31]=imm[12]=1, inst[30:25]=imm[10:5]=111111,
        //   inst[11:8]=imm[4:1]=1000, inst[7]=imm[11]=1,
        //   inst[19:15]=rs1=00011, inst[24:20]=rs2=00000, inst[14:12]=001
        //   = 1_111111_00000_00011_001_1000_1_1100011
        //   = 1111_1110_0000_0001_1001_1000_1110_0011 = 0xFE019 8E3
        imem[8] = 32'hFE0198E3;
        // sw   x2, 0(x8)   store result 0x00242023
        // sw rs2=x2=00010, rs1=x8=01000, imm=0
        // 0000000_00010_01000_010_00000_0100011 = 0x00242023
        imem[9] = 32'h00242023;
        // halt
        imem[10] = 32'h0000006F;

        run_cycles(120);  // plenty of cycles for 8 loop iterations
        check_dmem(3, 0, 32'd55);  // fib(10) = 55

        $display("\n=== Final: %0d/%0d passed ===", passed, passed + failed);
        if (failed == 0)
            $display("ALL INTEGRATION TESTS PASSED o/");
        else
            $display("%0d TESTS FAILED", failed);

        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $display("ERROR: simulation timeout");
        $finish;
    end

endmodule
