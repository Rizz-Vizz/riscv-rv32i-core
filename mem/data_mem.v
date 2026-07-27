`include "../rtl/defines.vh"

module data_mem #(
    parameter MEM_DEPTH  = 4096,       // 16 KB of data RAM
    parameter HEX_FILE   = "",         // optional initialisation file
    parameter INIT_ZERO  = 1
) (
    input  wire        clk,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    input  wire [3:0]  byte_en,
    input  wire        we,
    input  wire        re,
    output reg  [31:0] rdata,

    // MMIO outputs (connected to FPGA top or observed in testbench)
    output reg  [31:0] gpio_out,
    output wire        uart_tx_valid,
    output wire [7:0]  uart_tx_data
);

    reg [31:0] ram [0:MEM_DEPTH-1];

    // UART output strobe registers (one-cycle pulse on SW to UART_BASE)
    reg        uart_valid_r;
    reg [7:0]  uart_data_r;

    integer i;
    initial begin
        if (INIT_ZERO)
            for (i = 0; i < MEM_DEPTH; i = i + 1)
                ram[i] = 32'h0;
        if (HEX_FILE != "")
            $readmemh(HEX_FILE, ram);
        gpio_out     = 32'h0;
        uart_valid_r = 1'b0;
        uart_data_r  = 8'h0;
    end

    assign uart_tx_valid = uart_valid_r;
    assign uart_tx_data  = uart_data_r;

    always @(posedge clk) begin
        uart_valid_r <= 1'b0;   // default: no UART output this cycle

        if (we) begin
            // ---- UART TX register ----
            if (addr == `UART_BASE) begin
                uart_valid_r <= 1'b1;
                uart_data_r  <= wdata[7:0];
                // Simulation: print the character to stdout immediately
                $write("%c", wdata[7:0]);
            end
            // ---- GPIO output register ----
            else if (addr == `GPIO_BASE) begin
                gpio_out <= wdata;
            end
            // ---- Data RAM ----
            else if ((addr >= `DMEM_BASE) && (addr <= `DMEM_END)) begin
                // Word index from byte address
                if (byte_en[0]) ram[addr[13:2]][7:0]   <= wdata[7:0];
                if (byte_en[1]) ram[addr[13:2]][15:8]  <= wdata[15:8];
                if (byte_en[2]) ram[addr[13:2]][23:16] <= wdata[23:16];
                if (byte_en[3]) ram[addr[13:2]][31:24] <= wdata[31:24];
            end
        end
    end

    always @(*) begin
        rdata = 32'h0;
        if (re) begin
            if ((addr >= `DMEM_BASE) && (addr <= `DMEM_END))
                rdata = ram[addr[13:2]];
            else if (addr == `GPIO_BASE)
                rdata = gpio_out;
            else
                rdata = 32'hDEAD_BEEF;  // unmapped read — obvious in waveforms
        end
    end

endmodule
