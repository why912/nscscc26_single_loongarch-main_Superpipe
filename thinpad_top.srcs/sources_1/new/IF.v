`include "my_cpu.vh"
module IF (
    input  wire                         clk,
    input  wire                         reset,

    output wire                         IF_to_ID_valid,
    input  wire                         ID_allow_in,

    //to ID
    output wire [`IF_to_ID_WIDTH-1:0]   IF_to_ID_BUS,

    input  wire [      `BR_WIDTH-1:0]   br_bus,

    output reg                          inst_sram_req,
    output reg [31:0]                   inst_sram_addr,
    input  wire                         inst_sram_addr_ok,
    input  wire                         inst_sram_data_ok,
    input  wire [31:0]                  inst_sram_rdata,

    //from btb
    output wire [31:0]                  fetch_pc,
    output wire                         fetch_en,
    input  wire [31:0]                  ret_pc,
    input  wire                         taken,
    input  wire                         ret_en,
    input  wire [ 3:0]                  ret_index
);

assign fetch_pc = nextpc;
assign fetch_en = to_IF_valid & IF_allow_in ;


parameter IDLE = 2'd0;
parameter REQ  = 2'd1;
parameter RTN  = 2'd2;
parameter BRT  = 2'd3;


reg [1:0] main_cur;
always @(posedge clk) begin
    if(reset)begin
        main_cur <= RTN;
    end else if(br_taken & main_cur != REQ & ~inst_sram_data_ok & inst_req_is_full & ~r_buf_enable)begin
        main_cur <= BRT;
    end else
    begin
        case (main_cur)
            RTN:begin
                if(IF_allow_in)begin
                    main_cur <= REQ;
                    inst_sram_req <= 1'b1;
                    inst_sram_addr <= nextpc;
                end
            end 
            REQ:begin
                if(inst_sram_addr_ok)begin
                    main_cur <= RTN;
                    inst_sram_req <= 1'b0;
                end
            end
            BRT:begin
                inst_sram_req <= 1'b0;
                if(!inst_req_is_full)begin
                    main_cur <= RTN;
                    
                end
            end
        endcase
    end
end

reg inst_req_is_full;

always @(posedge clk) begin
    if(reset)begin
        inst_req_is_full <= 1'b0;
    end else if(inst_sram_addr_ok)begin
        inst_req_is_full <= 1'b1;
    end else if(inst_sram_data_ok)begin
        inst_req_is_full <= 1'b0;
    end
end



/******************pre-IF stage******************/

wire to_IF_valid;
wire pre_IF_ReadyGo;

assign pre_IF_ReadyGo = main_cur == RTN;
assign to_IF_valid    = ~reset & pre_IF_ReadyGo;

reg  [31:0] pc;
wire [31:0] seq_pc;
wire [31:0] nextpc;
wire         br_taken;
wire [31:0]  br_target;

assign {br_taken,br_target} = br_bus;
assign seq_pc = pc + 3'h4;
assign nextpc = br_taken    ? br_target   :
                r_br_taken  ? r_br_target : 
                (ret_en & taken) ? ret_pc :  
                r_btb_taken ? r_btb_target : seq_pc;

reg         r_br_taken;
reg [31:0]  r_br_target;

reg         r_btb_taken;
reg [31:0]  r_btb_target;
reg         r_btb_en;
reg [3:0]   r_btb_index;

always @(posedge clk) begin
    if(reset | (to_IF_valid & IF_allow_in))begin
        r_br_taken <= 1'b0;
        r_btb_taken <= 1'b0;
        r_btb_en    <= 1'b0;
    end else if (br_taken) begin
        r_br_taken <= 1'b1;
        r_br_target<= br_target;
    end else if (ret_en & taken)begin
        r_btb_target <= ret_pc;
        r_btb_taken  <= taken;
        r_btb_en     <= ret_en;
        r_btb_index  <= ret_index;
    end
end

// assign inst_sram_req   = ~reset & IF_allow_in;
// assign inst_sram_addr  = nextpc;

// always @(posedge clk) begin
//     if(reset | inst_sram_addr_ok)   inst_sram_req <= 1'b0;
//     else if(IF_allow_in)begin
//         inst_sram_req <= 1'b1;
//         inst_sram_addr <=nextpc;
//     end
// end 

/******************IF stage******************/
wire    IF_allow_in;
wire    IF_ReadyGo;
reg     IF_valid;

assign IF_ReadyGo     = inst_sram_data_ok | r_buf_enable;
assign IF_allow_in    = !IF_valid || IF_ReadyGo && ID_allow_in;
assign IF_to_ID_valid = IF_valid && IF_ReadyGo && ~br_taken && ~r_br_taken;

always @(posedge clk) begin
    if(reset)begin
        IF_valid <= 1'b0;
    end else if(IF_allow_in)begin
        IF_valid <= to_IF_valid;
    end
end

always @(posedge clk) begin
    if (reset) begin
        // pc <= 32'h1bfffffc;
        pc <= 32'h7ffffffc;
    end
    else if (IF_allow_in && to_IF_valid) begin
        pc <= nextpc;
    end 
end 

wire [31:0] inst;
assign inst = inst_sram_rdata;

reg [31:0]  r_buf_inst;
reg [31:0]  r_buf_pc;
reg         r_buf_enable;


always @(posedge clk) begin
    if(reset | (IF_ReadyGo && ID_allow_in))begin
        r_buf_enable <=1'b0;
    end else if(inst_sram_data_ok && ~ID_allow_in)begin
        r_buf_inst      <= inst;
        r_buf_pc        <= pc;
        r_buf_enable    <= 1'b1;
    end
end

assign IF_to_ID_BUS = r_buf_enable ? {r_btb_target,r_btb_index,r_btb_en,r_btb_taken,r_buf_pc,r_buf_inst} :
                                     {r_btb_target,r_btb_index,r_btb_en,r_btb_taken,pc,inst};

endmodule