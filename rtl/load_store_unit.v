`include "defines.vh"

module load_store_unit (
    // Address and control
    input  wire [31:0] addr,          // effective byte address from ALU
    input  wire [2:0]  funct3,        // instruction[14:12]
    input  wire        mem_write,
    input  wire        mem_read,

    // Store data path
    input  wire [31:0] rs2_data,      // data to write (pre-shift)
    output reg  [31:0] store_data,    // byte-lane-aligned write data
    output reg  [3:0]  byte_en,       // write byte enables

    // Load data path
    input  wire [31:0] raw_rdata,     // raw word from memory
    output reg  [31:0] load_data      // sign/zero-extended result
);

    wire [1:0] byte_offset = addr[1:0];  // which byte within the word

    always @(*) begin
        store_data = 32'h0;
        byte_en    = 4'b0000;

        if (mem_write) begin
            case (funct3)
                `F3_SB : begin   // store byte
                    case (byte_offset)
                        2'b00 : begin byte_en = 4'b0001; store_data = {24'h0, rs2_data[7:0]}; end
                        2'b01 : begin byte_en = 4'b0010; store_data = {16'h0, rs2_data[7:0], 8'h0}; end
                        2'b10 : begin byte_en = 4'b0100; store_data = {8'h0, rs2_data[7:0], 16'h0}; end
                        2'b11 : begin byte_en = 4'b1000; store_data = {rs2_data[7:0], 24'h0}; end
                    endcase
                end
                `F3_SH : begin   // store halfword (must be 2-byte aligned)
                    case (byte_offset)
                        2'b00 : begin byte_en = 4'b0011; store_data = {16'h0, rs2_data[15:0]}; end
                        2'b10 : begin byte_en = 4'b1100; store_data = {rs2_data[15:0], 16'h0}; end
                        default : begin byte_en = 4'b0000; store_data = 32'h0; end // misaligned
                    endcase
                end
                `F3_SW : begin   // store word (must be 4-byte aligned)
                    byte_en    = 4'b1111;
                    store_data = rs2_data;
                end
                default : begin
                    byte_en    = 4'b0000;
                    store_data = 32'h0;
                end
            endcase
        end
    end

    always @(*) begin
        load_data = 32'h0;

        if (mem_read) begin
            case (funct3)
                `F3_LB : begin   // signed byte
                    case (byte_offset)
                        2'b00 : load_data = {{24{raw_rdata[7]}},  raw_rdata[7:0]};
                        2'b01 : load_data = {{24{raw_rdata[15]}}, raw_rdata[15:8]};
                        2'b10 : load_data = {{24{raw_rdata[23]}}, raw_rdata[23:16]};
                        2'b11 : load_data = {{24{raw_rdata[31]}}, raw_rdata[31:24]};
                    endcase
                end
                `F3_LH : begin   // signed halfword
                    case (byte_offset)
                        2'b00 : load_data = {{16{raw_rdata[15]}}, raw_rdata[15:0]};
                        2'b10 : load_data = {{16{raw_rdata[31]}}, raw_rdata[31:16]};
                        default : load_data = 32'h0;  // misaligned
                    endcase
                end
                `F3_LW : load_data = raw_rdata;  // full word, no extension needed
                `F3_LBU : begin  // unsigned byte
                    case (byte_offset)
                        2'b00 : load_data = {24'h0, raw_rdata[7:0]};
                        2'b01 : load_data = {24'h0, raw_rdata[15:8]};
                        2'b10 : load_data = {24'h0, raw_rdata[23:16]};
                        2'b11 : load_data = {24'h0, raw_rdata[31:24]};
                    endcase
                end
                `F3_LHU : begin  // unsigned halfword
                    case (byte_offset)
                        2'b00 : load_data = {16'h0, raw_rdata[15:0]};
                        2'b10 : load_data = {16'h0, raw_rdata[31:16]};
                        default : load_data = 32'h0;
                    endcase
                end
                default : load_data = raw_rdata;
            endcase
        end
    end

endmodule
