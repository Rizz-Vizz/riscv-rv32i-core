`timescale 1ns/1ps
`include "../rtl/defines.vh"

module tb_alu;

    // DUT signals
    reg  [31:0] src_a;
    reg  [31:0] src_b;
    reg  [3:0]  alu_op;
    wire [31:0] result;
    wire        zero;

    // Instantiate DUT
    alu dut (
        .src_a  (src_a),
        .src_b  (src_b),
        .alu_op (alu_op),
        .result (result),
        .zero   (zero)
    );

    // Counters
    integer passed, failed, total;

    // Task: check one ALU result
    task check;
        input [63:0] test_id;
        input [31:0] expected;
        input [31:0] exp_zero;
        begin
            total = total + 1;
            #1;   // let combinational logic settle
            if (result !== expected || zero !== exp_zero[0]) begin
                $display("FAIL  test%0d  op=%b  a=%h  b=%h  got=%h  expected=%h  zero=%b",
                          test_id, alu_op, src_a, src_b, result, expected, zero);
                failed = failed + 1;
            end else begin
                $display("PASS  test%0d  op=%b  result=%h", test_id, alu_op, result);
                passed = passed + 1;
            end
        end
    endtask

    initial begin
        passed = 0; failed = 0; total = 0;
        $display("=== ALU Unit Test ===");

        // -- ADD --
        alu_op = `ALU_ADD; src_a = 32'h0000_0003; src_b = 32'h0000_0004; check(1,  32'h7, 1'b0);
        alu_op = `ALU_ADD; src_a = 32'hFFFF_FFFF; src_b = 32'h0000_0001; check(2,  32'h0, 1'b1); // overflow to 0
        alu_op = `ALU_ADD; src_a = 32'h7FFF_FFFF; src_b = 32'h0000_0001; check(3,  32'h8000_0000, 1'b0);

        // -- SUB --
        alu_op = `ALU_SUB; src_a = 32'h0000_000A; src_b = 32'h0000_0003; check(4,  32'h7, 1'b0);
        alu_op = `ALU_SUB; src_a = 32'h0000_0005; src_b = 32'h0000_0005; check(5,  32'h0, 1'b1);

        // -- AND --
        alu_op = `ALU_AND; src_a = 32'hFF00_FF00; src_b = 32'h0FF0_0FF0; check(6,  32'h0F00_0F00, 1'b0);
        alu_op = `ALU_AND; src_a = 32'hAAAA_AAAA; src_b = 32'h5555_5555; check(7,  32'h0, 1'b1);

        // -- OR --
        alu_op = `ALU_OR;  src_a = 32'hFF00_0000; src_b = 32'h00FF_0000; check(8,  32'hFFFF_0000, 1'b0);

        // -- XOR --
        alu_op = `ALU_XOR; src_a = 32'hAAAA_AAAA; src_b = 32'hAAAA_AAAA; check(9,  32'h0, 1'b1);
        alu_op = `ALU_XOR; src_a = 32'hAAAA_AAAA; src_b = 32'h5555_5555; check(10, 32'hFFFF_FFFF, 1'b0);

        // -- SLL --
        alu_op = `ALU_SLL; src_a = 32'h0000_0001; src_b = 32'h0000_0004; check(11, 32'h0000_0010, 1'b0);
        alu_op = `ALU_SLL; src_a = 32'h0000_0001; src_b = 32'h0000_001F; check(12, 32'h8000_0000, 1'b0);

        // -- SRL (logical) --
        alu_op = `ALU_SRL; src_a = 32'h8000_0000; src_b = 32'h0000_0004; check(13, 32'h0800_0000, 1'b0);
        alu_op = `ALU_SRL; src_a = 32'hFFFF_FFFF; src_b = 32'h0000_001F; check(14, 32'h0000_0001, 1'b0);

        // -- SRA (arithmetic) --
        alu_op = `ALU_SRA; src_a = 32'h8000_0000; src_b = 32'h0000_0004; check(15, 32'hF800_0000, 1'b0); // sign extended
        alu_op = `ALU_SRA; src_a = 32'h4000_0000; src_b = 32'h0000_0004; check(16, 32'h0400_0000, 1'b0);

        // -- SLT (signed) --
        alu_op = `ALU_SLT; src_a = 32'hFFFF_FFFF; src_b = 32'h0000_0001; check(17, 32'h1, 1'b0); // -1 < 1
        alu_op = `ALU_SLT; src_a = 32'h0000_0001; src_b = 32'hFFFF_FFFF; check(18, 32'h0, 1'b1); //  1 > -1

        // -- SLTU (unsigned) --
        alu_op = `ALU_SLTU; src_a = 32'h0000_0001; src_b = 32'hFFFF_FFFF; check(19, 32'h1, 1'b0); // 1 < 2^32-1
        alu_op = `ALU_SLTU; src_a = 32'hFFFF_FFFF; src_b = 32'h0000_0001; check(20, 32'h0, 1'b1);

        // -- LUI passthrough --
        alu_op = `ALU_LUI; src_a = 32'hDEAD_BEEF; src_b = 32'hABCD_E000; check(21, 32'hABCD_E000, 1'b0);

        $display("\n=== Results: %0d/%0d passed ===", passed, total);
        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TESTS FAILED", failed);

        $finish;
    end

endmodule
