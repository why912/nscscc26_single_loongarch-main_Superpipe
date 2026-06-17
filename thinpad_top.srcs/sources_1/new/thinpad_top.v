module thinpad_top(
    input wire clk_50M,
    input wire clk_11M0592,

    input wire clock_btn,
    input wire reset_btn,

    input  wire[3:0]  touch_btn,
    input  wire[31:0] dip_sw,
    output wire[15:0] leds,
    output wire[7:0]  dpy0,
    output wire[7:0]  dpy1,

    inout wire[31:0] base_ram_data,
    output wire[19:0] base_ram_addr,
    output wire[3:0] base_ram_be_n,
    output wire base_ram_ce_n,
    output wire base_ram_oe_n,
    output wire base_ram_we_n,

    inout wire[31:0] ext_ram_data,
    output wire[19:0] ext_ram_addr,
    output wire[3:0] ext_ram_be_n,
    output wire ext_ram_ce_n,
    output wire ext_ram_oe_n,
    output wire ext_ram_we_n,

    output wire txd,
    input  wire rxd,

    output wire [22:0]flash_a,
    inout  wire [15:0]flash_d,
    output wire flash_rp_n,
    output wire flash_vpen,
    output wire flash_ce_n,
    output wire flash_oe_n,
    output wire flash_we_n,
    output wire flash_byte_n,

    output wire[2:0] video_red,
    output wire[2:0] video_green,
    output wire[1:0] video_blue,
    output wire video_hsync,
    output wire video_vsync,
    output wire video_clk,
    output wire video_de
);

wire cpu_clk = clk_50M;

reg [3:0] reset_sync;
always @(posedge cpu_clk or posedge reset_btn) begin
    if (reset_btn) begin
        reset_sync <= 4'hf;
    end else begin
        reset_sync <= {reset_sync[2:0], 1'b0};
    end
end

wire cpu_resetn = ~reset_sync[3];

wire cpu_inst_req;
wire cpu_inst_wr;
wire [1:0] cpu_inst_size;
wire [3:0] cpu_inst_wstrb;
wire [31:0] cpu_inst_addr;
wire [31:0] cpu_inst_wdata;
wire cpu_inst_addr_ok;
wire cpu_inst_data_ok;
wire [31:0] cpu_inst_rdata;

wire cpu_data_req;
wire cpu_data_wr;
wire [1:0] cpu_data_size;
wire [3:0] cpu_data_wstrb;
wire [31:0] cpu_data_addr;
wire [31:0] cpu_data_wdata;
wire cpu_data_addr_ok;
wire cpu_data_data_ok;
wire [31:0] cpu_data_rdata;

wire [31:0] debug_wb_pc;
wire [3:0]  debug_wb_rf_we;
wire [4:0]  debug_wb_rf_wnum;
wire [31:0] debug_wb_rf_wdata;

mycpu_top u_cpu(
    .clk               (cpu_clk),
    .resetn            (cpu_resetn),

    .inst_sram_req     (cpu_inst_req),
    .inst_sram_wr      (cpu_inst_wr),
    .inst_sram_size    (cpu_inst_size),
    .inst_sram_addr    (cpu_inst_addr),
    .inst_sram_wstrb   (cpu_inst_wstrb),
    .inst_sram_wdata   (cpu_inst_wdata),
    .inst_sram_addr_ok (cpu_inst_addr_ok),
    .inst_sram_data_ok (cpu_inst_data_ok),
    .inst_sram_rdata   (cpu_inst_rdata),

    .data_sram_req     (cpu_data_req),
    .data_sram_wr      (cpu_data_wr),
    .data_sram_size    (cpu_data_size),
    .data_sram_addr    (cpu_data_addr),
    .data_sram_wstrb   (cpu_data_wstrb),
    .data_sram_wdata   (cpu_data_wdata),
    .data_sram_addr_ok (cpu_data_addr_ok),
    .data_sram_data_ok (cpu_data_data_ok),
    .data_sram_rdata   (cpu_data_rdata),

    .debug_wb_pc       (debug_wb_pc),
    .debug_wb_rf_we    (debug_wb_rf_we),
    .debug_wb_rf_wnum  (debug_wb_rf_wnum),
    .debug_wb_rf_wdata (debug_wb_rf_wdata)
);

interconnect u_interconnect(
    .clk               (cpu_clk),
    .reset             (~cpu_resetn),

    .inst_sram_req     (cpu_inst_req),
    .inst_sram_wr      (cpu_inst_wr),
    .inst_sram_size    (cpu_inst_size),
    .inst_sram_wstrb   (cpu_inst_wstrb),
    .inst_sram_addr    (cpu_inst_addr),
    .inst_sram_wdata   (cpu_inst_wdata),
    .inst_sram_addr_ok (cpu_inst_addr_ok),
    .inst_sram_data_ok (cpu_inst_data_ok),
    .inst_sram_rdata   (cpu_inst_rdata),

    .data_sram_req     (cpu_data_req),
    .data_sram_wr      (cpu_data_wr),
    .data_sram_size    (cpu_data_size),
    .data_sram_wstrb   (cpu_data_wstrb),
    .data_sram_addr    (cpu_data_addr),
    .data_sram_wdata   (cpu_data_wdata),
    .data_sram_addr_ok (cpu_data_addr_ok),
    .data_sram_data_ok (cpu_data_data_ok),
    .data_sram_rdata   (cpu_data_rdata),

    .base_ram_data     (base_ram_data),
    .base_ram_addr     (base_ram_addr),
    .base_ram_be_n     (base_ram_be_n),
    .base_ram_ce_n     (base_ram_ce_n),
    .base_ram_oe_n     (base_ram_oe_n),
    .base_ram_we_n     (base_ram_we_n),

    .ext_ram_data      (ext_ram_data),
    .ext_ram_addr      (ext_ram_addr),
    .ext_ram_be_n      (ext_ram_be_n),
    .ext_ram_ce_n      (ext_ram_ce_n),
    .ext_ram_oe_n      (ext_ram_oe_n),
    .ext_ram_we_n      (ext_ram_we_n),

    .rxd               (rxd),
    .txd               (txd)
);

assign leds = debug_wb_pc[17:2];

SEG7_LUT seg_low(
    .oSEG1(dpy0),
    .iDIG(debug_wb_pc[5:2])
);

SEG7_LUT seg_high(
    .oSEG1(dpy1),
    .iDIG(debug_wb_pc[9:6])
);

assign flash_a = 23'b0;
assign flash_d = 16'bz;
assign flash_rp_n = 1'b1;
assign flash_vpen = 1'b1;
assign flash_ce_n = 1'b1;
assign flash_oe_n = 1'b1;
assign flash_we_n = 1'b1;
assign flash_byte_n = 1'b1;

assign video_red = 3'b0;
assign video_green = 3'b0;
assign video_blue = 2'b0;
assign video_hsync = 1'b1;
assign video_vsync = 1'b1;
assign video_clk = clk_50M;
assign video_de = 1'b0;

endmodule
