module sram_ctrl (
    input  wire        clk,
    input  wire        reset,

    output wire        idle,

    input  wire        sram_req,
    input  wire        sram_wr,
    input  wire [ 1:0] sram_size,
    input  wire [ 3:0] sram_wstrb,
    input  wire [31:0] sram_addr,
    input  wire [31:0] sram_wdata,
    output wire        sram_addr_ok,
    output wire        sram_data_ok,
    output wire [31:0] sram_rdata,

    inout  wire [31:0] ram_data,
    output wire [19:0] ram_addr,
    output wire [ 3:0] ram_be_n,
    output wire        ram_ce_n,
    output wire        ram_oe_n,
    output wire        ram_we_n
);

localparam S_IDLE  = 2'd0;
localparam S_WAIT  = 2'd1;
localparam S_DONE  = 2'd2;

localparam READ_LATENCY  = 3'd4;
localparam WRITE_LATENCY = 3'd3;

reg [1:0]  state;
reg [2:0]  wait_left;
reg        write_r;
reg [19:0] addr_r;
reg [ 3:0] be_n_r;
reg [31:0] wdata_r;
reg [31:0] rdata_r;
reg        addr_ok_r;
reg        data_ok_r;

assign idle = state == S_IDLE;
assign sram_addr_ok = addr_ok_r;
assign sram_data_ok = data_ok_r;
assign sram_rdata = rdata_r;

assign ram_addr = addr_r;
assign ram_be_n = be_n_r;
assign ram_ce_n = (state == S_IDLE);
assign ram_oe_n = !(state == S_WAIT && !write_r);
assign ram_we_n = !(state == S_WAIT &&  write_r);
assign ram_data = (state == S_WAIT && write_r) ? wdata_r : 32'bz;

wire [3:0] write_be = (sram_size == 2'b00) ? (4'b0001 << sram_addr[1:0]) :
                      (sram_size == 2'b01) ? (sram_addr[1] ? 4'b1100 : 4'b0011) :
                                             sram_wstrb;

always @(posedge clk) begin
    if (reset) begin
        state <= S_IDLE;
        wait_left <= 3'b0;
        write_r <= 1'b0;
        addr_r <= 20'b0;
        be_n_r <= 4'b1111;
        wdata_r <= 32'b0;
        rdata_r <= 32'b0;
        addr_ok_r <= 1'b0;
        data_ok_r <= 1'b0;
    end else begin
        addr_ok_r <= 1'b0;
        data_ok_r <= 1'b0;

        case (state)
            S_IDLE: begin
                if (sram_req) begin
                    write_r <= sram_wr;
                    addr_r <= sram_addr[21:2];
                    be_n_r <= sram_wr ? ~write_be : 4'b0000;
                    wdata_r <= sram_wdata;
                    wait_left <= sram_wr ? WRITE_LATENCY : READ_LATENCY;
                    addr_ok_r <= 1'b1;
                    state <= S_WAIT;
                end
            end

            S_WAIT: begin
                if (wait_left == 3'b0) begin
                    if (!write_r) begin
                        rdata_r <= ram_data;
                    end
                    data_ok_r <= 1'b1;
                    state <= S_DONE;
                end else begin
                    wait_left <= wait_left - 3'd1;
                end
            end

            S_DONE: begin
                be_n_r <= 4'b1111;
                state <= S_IDLE;
            end

            default: begin
                state <= S_IDLE;
            end
        endcase
    end
end

endmodule
