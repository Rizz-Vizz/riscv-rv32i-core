module fetch_unit (
    input  wire        clk,
    input  wire        rst_n,       // active-low synchronous reset
    input  wire [31:0] pc_next,     // next PC (from branch/jump/sequential mux)

    output reg  [31:0] pc,          // current PC (sent to instruction memory)
    output wire [31:0] pc_plus4     // PC + 4 (return address / default next PC)
);

    assign pc_plus4 = pc + 32'd4;

    always @(posedge clk) begin
        if (!rst_n)
            pc <= 32'h0000_0000;
        else
            pc <= pc_next;
    end

endmodule
