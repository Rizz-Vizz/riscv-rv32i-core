`timescale 1ns/1ps

module tb_register_file;

    reg        clk, rst_n;
    reg  [4:0] rs1_addr, rs2_addr, rd_addr;
    reg  [31:0] rd_data;
    reg        we;
    wire [31:0] rs1_data, rs2_data;

    integer passed, failed;

    register_file dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .rs1_addr (rs1_addr),
        .rs2_addr (rs2_addr),
        .rs1_data (rs1_data),
        .rs2_data (rs2_data),
        .rd_addr  (rd_addr),
        .rd_data  (rd_data),
        .we       (we)
    );

    // 10 ns clock
    always #5 clk = ~clk;

    task check_val;
        input [63:0] id;
        input [31:0] got;
        input [31:0] expected;
        begin
            if (got !== expected) begin
                $display("FAIL  test%0d  got=%h  expected=%h", id, got, expected);
                failed = failed + 1;
            end else begin
                $display("PASS  test%0d  value=%h", id, got);
                passed = passed + 1;
            end
        end
    endtask

    task write_reg;
        input [4:0]  addr;
        input [31:0] data;
        begin
            @(negedge clk);
            rd_addr = addr;
            rd_data = data;
            we      = 1'b1;
            @(posedge clk); #1;
            we      = 1'b0;
        end
    endtask

    initial begin
        clk = 0; rst_n = 0; we = 0;
        rs1_addr = 0; rs2_addr = 0; rd_addr = 0; rd_data = 0;
        passed = 0; failed = 0;
        $display("=== Register File Unit Test ===");

        // Apply reset for 2 cycles
        repeat(2) @(posedge clk);
        rst_n = 1;
        @(posedge clk); #1;

        // -- Test 1: x0 reads 0 after reset --
        rs1_addr = 5'd0;
        #1; check_val(1, rs1_data, 32'h0);

        // -- Test 2: write to x0 must have no effect --
        write_reg(5'd0, 32'hDEAD_BEEF);
        rs1_addr = 5'd0; #1;
        check_val(2, rs1_data, 32'h0);

        // -- Test 3: write/read round-trip on x1 --
        write_reg(5'd1, 32'hCAFE_BABE);
        rs1_addr = 5'd1; #1;
        check_val(3, rs1_data, 32'hCAFE_BABE);

        // -- Test 4: write x15, read via both ports simultaneously --
        write_reg(5'd15, 32'hA5A5_A5A5);
        rs1_addr = 5'd1;   // x1 = 0xCAFEBABE
        rs2_addr = 5'd15;  // x15 = 0xA5A5A5A5
        #1;
        check_val(4, rs1_data, 32'hCAFE_BABE);
        check_val(5, rs2_data, 32'hA5A5_A5A5);

        // -- Test 5: write all registers, verify no aliasing --
        begin : FILL
            integer k;
            for (k = 1; k < 32; k = k + 1)
                write_reg(k[4:0], k * 32'h1000_0000);
        end

        begin : VERIFY
            integer k;
            for (k = 1; k < 32; k = k + 1) begin
                rs1_addr = k[4:0]; #1;
                check_val(100 + k, rs1_data, k * 32'h1000_0000);
            end
        end

        // -- Test 6: synchronous reset clears all --
        rst_n = 0;
        @(posedge clk); #1;
        rst_n = 1;
        begin : CHK_RST
            integer k;
            for (k = 0; k < 32; k = k + 1) begin
                rs1_addr = k[4:0]; #1;
                check_val(200 + k, rs1_data, 32'h0);
            end
        end

        $display("\n=== Results: %0d/%0d passed ===", passed, passed + failed);
        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TESTS FAILED", failed);

        $finish;
    end

endmodule
