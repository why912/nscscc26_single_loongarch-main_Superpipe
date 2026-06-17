`include "cpu_defs.vh"

module interconnect (
    input  wire        clk,
    input  wire        reset,

    input  wire        inst_sram_req,
    input  wire        inst_sram_wr,
    input  wire [ 1:0] inst_sram_size,
    input  wire [ 3:0] inst_sram_wstrb,
    input  wire [31:0] inst_sram_addr,
    input  wire [31:0] inst_sram_wdata,
    output wire        inst_sram_addr_ok,
    output wire        inst_sram_data_ok,
    output wire [31:0] inst_sram_rdata,

    input  wire        data_sram_req,
    input  wire        data_sram_wr,
    input  wire [ 1:0] data_sram_size,
    input  wire [ 3:0] data_sram_wstrb,
    input  wire [31:0] data_sram_addr,
    input  wire [31:0] data_sram_wdata,
    output wire        data_sram_addr_ok,
    output wire        data_sram_data_ok,
    output wire [31:0] data_sram_rdata,

    inout  wire [31:0] base_ram_data,
    output wire [19:0] base_ram_addr,
    output wire [ 3:0] base_ram_be_n,
    output wire        base_ram_ce_n,
    output wire        base_ram_oe_n,
    output wire        base_ram_we_n,

    inout  wire [31:0] ext_ram_data,
    output wire [19:0] ext_ram_addr,
    output wire [ 3:0] ext_ram_be_n,
    output wire        ext_ram_ce_n,
    output wire        ext_ram_oe_n,
    output wire        ext_ram_we_n,

    input  wire        rxd,
    output wire        txd
);

localparam T_BASE = 2'd0;
localparam T_EXT  = 2'd1;
localparam T_UART = 2'd2;
localparam T_NONE = 2'd3;

localparam S_IDLE      = 3'd0;
localparam S_RAM_ADDR  = 3'd1;
localparam S_RAM_DATA  = 3'd2;
localparam S_UART_ADDR = 3'd3;
localparam S_UART_DATA = 3'd4;
localparam S_NULL_ADDR = 3'd5;
localparam S_NULL_DATA = 3'd6;

wire choose_data = data_sram_req;
wire choose_inst = !data_sram_req && inst_sram_req;

wire [31:0] req_addr  = choose_data ? data_sram_addr  : inst_sram_addr;
wire [31:0] req_wdata = choose_data ? data_sram_wdata : inst_sram_wdata;
wire [ 3:0] req_wstrb = choose_data ? data_sram_wstrb : inst_sram_wstrb;
wire [ 1:0] req_size  = choose_data ? data_sram_size  : inst_sram_size;
wire        req_wr    = choose_data ? data_sram_wr    : inst_sram_wr;

wire addr_in_ram = req_addr[31:23] == 9'b1000_0000_0;
wire addr_uart   = req_addr == `CPU_UART_DATA_ADDR || req_addr == `CPU_UART_STAT_ADDR;
wire [1:0] decoded_target = addr_in_ram ? (req_addr[22] ? T_EXT : T_BASE) :
                            addr_uart   ? T_UART : T_NONE;

reg [2:0]  state;
reg        owner_data_r;
reg [1:0]  target_r;
reg        wr_r;
reg [1:0]  size_r;
reg [3:0]  wstrb_r;
reg [31:0] addr_r;
reg [31:0] wdata_r;

wire issue_req = state == S_IDLE && (choose_data || choose_inst);

always @(posedge clk) begin
    if (reset) begin
        state <= S_IDLE;
        owner_data_r <= 1'b0;
        target_r <= T_NONE;
        wr_r <= 1'b0;
        size_r <= 2'b10;
        wstrb_r <= 4'b0;
        addr_r <= 32'b0;
        wdata_r <= 32'b0;
    end else begin
        case (state)
            S_IDLE: begin
                if (issue_req) begin
                    owner_data_r <= choose_data;
                    target_r <= decoded_target;
                    wr_r <= req_wr;
                    size_r <= req_size;
                    wstrb_r <= req_wstrb;
                    addr_r <= req_addr;
                    wdata_r <= req_wdata;
                    if (decoded_target == T_UART) begin
                        state <= S_UART_ADDR;
                    end else if (decoded_target == T_NONE) begin
                        state <= S_NULL_ADDR;
                    end else begin
                        state <= S_RAM_ADDR;
                    end
                end
            end

            S_RAM_ADDR: begin
                if ((target_r == T_BASE && base_sram_addr_ok) ||
                    (target_r == T_EXT  && ext_sram_addr_ok)) begin
                    state <= S_RAM_DATA;
                end
            end

            S_RAM_DATA: begin
                if ((target_r == T_BASE && base_sram_data_ok) ||
                    (target_r == T_EXT  && ext_sram_data_ok)) begin
                    state <= S_IDLE;
                end
            end

            S_UART_ADDR: begin
                state <= S_UART_DATA;
            end

            S_UART_DATA: begin
                if (uart_data_ok) begin
                    state <= S_IDLE;
                end
            end

            S_NULL_ADDR: begin
                state <= S_NULL_DATA;
            end

            S_NULL_DATA: begin
                state <= S_IDLE;
            end

            default: begin
                state <= S_IDLE;
            end
        endcase
    end
end

wire ram_issue = state == S_RAM_ADDR;
wire base_req  = ram_issue && target_r == T_BASE;
wire ext_req   = ram_issue && target_r == T_EXT;

wire base_sram_idle;
wire base_sram_addr_ok;
wire base_sram_data_ok;
wire [31:0] base_sram_rdata;

wire ext_sram_idle;
wire ext_sram_addr_ok;
wire ext_sram_data_ok;
wire [31:0] ext_sram_rdata;

assign inst_sram_addr_ok = (!owner_data_r && state == S_RAM_ADDR && target_r == T_BASE && base_sram_addr_ok) ||
                           (!owner_data_r && state == S_RAM_ADDR && target_r == T_EXT  && ext_sram_addr_ok) ||
                           (!owner_data_r && state == S_NULL_ADDR);
assign data_sram_addr_ok = ( owner_data_r && state == S_RAM_ADDR && target_r == T_BASE && base_sram_addr_ok) ||
                           ( owner_data_r && state == S_RAM_ADDR && target_r == T_EXT  && ext_sram_addr_ok) ||
                           ( owner_data_r && state == S_UART_ADDR) ||
                           ( owner_data_r && state == S_NULL_ADDR);

assign inst_sram_data_ok = !owner_data_r &&
                           ((state == S_RAM_DATA && target_r == T_BASE && base_sram_data_ok) ||
                            (state == S_RAM_DATA && target_r == T_EXT  && ext_sram_data_ok) ||
                            (state == S_NULL_DATA));
assign data_sram_data_ok = owner_data_r &&
                           ((state == S_RAM_DATA && target_r == T_BASE && base_sram_data_ok) ||
                            (state == S_RAM_DATA && target_r == T_EXT  && ext_sram_data_ok) ||
                            (state == S_UART_DATA && uart_data_ok) ||
                            (state == S_NULL_DATA));

assign inst_sram_rdata = (target_r == T_BASE) ? base_sram_rdata :
                         (target_r == T_EXT ) ? ext_sram_rdata  : 32'b0;
assign data_sram_rdata = (target_r == T_BASE) ? base_sram_rdata :
                         (target_r == T_EXT ) ? ext_sram_rdata  :
                         (target_r == T_UART) ? {24'b0, uart_rdata} : 32'b0;

wire [31:0] ram_addr = addr_r;

sram_ctrl base_sram_ctrl(
    .clk          (clk),
    .reset        (reset),
    .idle         (base_sram_idle),
    .sram_req     (base_req),
    .sram_wr      (wr_r),
    .sram_size    (size_r),
    .sram_wstrb   (wstrb_r),
    .sram_addr    (ram_addr),
    .sram_wdata   (wdata_r),
    .sram_addr_ok (base_sram_addr_ok),
    .sram_data_ok (base_sram_data_ok),
    .sram_rdata   (base_sram_rdata),
    .ram_data     (base_ram_data),
    .ram_addr     (base_ram_addr),
    .ram_be_n     (base_ram_be_n),
    .ram_ce_n     (base_ram_ce_n),
    .ram_oe_n     (base_ram_oe_n),
    .ram_we_n     (base_ram_we_n)
);

sram_ctrl ext_sram_ctrl(
    .clk          (clk),
    .reset        (reset),
    .idle         (ext_sram_idle),
    .sram_req     (ext_req),
    .sram_wr      (wr_r),
    .sram_size    (size_r),
    .sram_wstrb   (wstrb_r),
    .sram_addr    (ram_addr),
    .sram_wdata   (wdata_r),
    .sram_addr_ok (ext_sram_addr_ok),
    .sram_data_ok (ext_sram_data_ok),
    .sram_rdata   (ext_sram_rdata),
    .ram_data     (ext_ram_data),
    .ram_addr     (ext_ram_addr),
    .ram_be_n     (ext_ram_be_n),
    .ram_ce_n     (ext_ram_ce_n),
    .ram_oe_n     (ext_ram_oe_n),
    .ram_we_n     (ext_ram_we_n)
);

wire       uart_req = state == S_UART_DATA;
wire [7:0] uart_rdata;
wire       uart_data_ok;

uart_ctrl #(
    .ClkFrequency(50000000)
) u_uart_ctrl(
    .clk          (clk),
    .reset        (reset),
    .uart_req     (uart_req),
    .uart_addr    (addr_r[2]),
    .uart_wr      (wr_r),
    .uart_wdata   (wdata_r[7:0]),
    .uart_rdata   (uart_rdata),
    .uart_data_ok (uart_data_ok),
    .rxd          (rxd),
    .txd          (txd)
);

endmodule
