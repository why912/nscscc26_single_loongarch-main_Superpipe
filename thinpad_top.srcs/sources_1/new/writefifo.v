module writefifo(
    input wire          clk,
    input wire          reset,

    //from EX
    input  wire         EX_data_sram_req,
    input  wire         EX_data_sram_wr,
    input  wire [ 1:0]  EX_data_sram_size,
    input  wire [ 3:0]  EX_data_sram_wstrb,
    input  wire [31:0]  EX_data_sram_addr,
    input  wire [31:0]  EX_data_sram_wdata,

    //to EX
    output wire         EX_data_sram_addr_ok,

    output wire         data_sram_req,
    output wire         data_sram_wr,
    output wire [1:0]   data_sram_size,
    output wire [31:0]  data_sram_addr, 
    output wire [3:0]   data_sram_wstrb,
    output wire [31:0]  data_sram_wdata,
    input  wire         data_sram_addr_ok,
    input  wire         data_sram_data_ok
);

parameter DEPTH = 2'd2;

reg [1:0]   fifo_data_sram_size  [DEPTH-1:0];
reg [3:0]   fifo_data_sram_wstrb [DEPTH-1:0];
reg [31:0]  fifo_data_sram_addr  [DEPTH-1:0];
reg [31:0]  fifo_data_sram_wdata [DEPTH-1:0];
reg [DEPTH-1:0] fifo_valid; //one hot code

reg wptr,rptr; // 0 for bit 0, 1 for bit 1;

wire fifo_is_full = &fifo_valid;
wire fifo_is_empty = ~(|fifo_valid);

wire req_wr = EX_data_sram_req & EX_data_sram_wr;
wire req_rd = EX_data_sram_req & ~EX_data_sram_wr & data_wr_idle;

wire direct_wr = req_wr & fifo_is_empty & data_wr_idle;

assign EX_data_sram_addr_ok = (req_wr | direct_wr)  ? ~fifo_is_full: 
                              req_rd ? data_sram_addr_ok : 1'b0;

parameter IDLE  = 2'd0;
parameter REQ   = 2'd1;
parameter WRITE = 2'd2;

reg [1:0] main_cur;

always @(posedge clk) begin
    if(reset)begin
        rptr        <= 1'b0;
        main_cur    <= IDLE;
        wptr        <= 1'b0;
        fifo_valid  <= 2'b00;
    end else begin
        case (main_cur)
            IDLE:begin
                if(fifo_valid[rptr] | direct_wr)begin
                    main_cur <= REQ;
                end 
            end 
            REQ:begin
                if(data_sram_addr_ok)begin
                    main_cur <= WRITE;
                end
            end 
            WRITE:begin
                if(data_sram_data_ok)begin
                    if(fifo_valid[~rptr] | direct_wr)begin
                        main_cur <= REQ;
                    end else begin
                        main_cur <= IDLE;
                    end
                    fifo_valid[rptr] <= 1'b0;
                    rptr <= ~rptr;
                end
            end
        endcase
    end

    if(req_wr & ~fifo_is_full)begin
        fifo_data_sram_addr[wptr]  <= EX_data_sram_addr;
        fifo_data_sram_wstrb[wptr] <= EX_data_sram_wstrb;
        fifo_data_sram_size[wptr]  <= EX_data_sram_size;
        fifo_data_sram_wdata[wptr] <= EX_data_sram_wdata;
        fifo_valid[wptr] <= 1'b1;
        wptr <= ~wptr;
    end
end

wire data_wr_req = main_cur == REQ;
wire data_wr_idle= main_cur == IDLE;

/************** interface **************/
assign data_sram_req    = req_rd ? 1'b1 : (data_wr_req | direct_wr);
assign data_sram_wr     = req_rd ? 1'b0 : (data_wr_req | direct_wr);
assign data_sram_size   = req_rd ? EX_data_sram_size : 
                          direct_wr ? EX_data_sram_size : fifo_data_sram_size[rptr];
assign data_sram_addr   = req_rd ? EX_data_sram_addr : 
                          direct_wr ? EX_data_sram_addr : fifo_data_sram_addr[rptr];
assign data_sram_wdata  = req_rd ? 32'b0 : 
                          direct_wr ? EX_data_sram_wdata : fifo_data_sram_wdata[rptr];
assign data_sram_wstrb  = req_rd ? EX_data_sram_wstrb : 
                          direct_wr ? EX_data_sram_wstrb : fifo_data_sram_wstrb[rptr];

endmodule
