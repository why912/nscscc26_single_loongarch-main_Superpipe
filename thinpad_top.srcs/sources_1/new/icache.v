module icache (
    input  wire         clk,
    input  wire         resetn,

    input  wire         valid,
    input  wire [31:0]  inst_addr,
    output wire         addr_ok,
    output wire         data_ok,
    output wire [31:0]  rdata,

    output wire         inst_sram_req,
    output wire         inst_sram_wr,
    output wire [1:0]   inst_sram_size,
    output wire [31:0]  inst_sram_addr,
    output wire [3:0]   inst_sram_wstrb,
    output wire [31:0]  inst_sram_wdata,
    input  wire         inst_sram_addr_ok,
    input  wire         inst_sram_data_ok,
    input  wire [31:0]  inst_sram_rdata
);

assign inst_sram_req = valid;
assign inst_sram_wr = 1'b0;
assign inst_sram_size = 2'b10;
assign inst_sram_addr = inst_addr;
assign inst_sram_wstrb = 4'b0;
assign inst_sram_wdata = 32'b0;

assign addr_ok = inst_sram_addr_ok;
assign data_ok = inst_sram_data_ok;
assign rdata = inst_sram_rdata;

endmodule
