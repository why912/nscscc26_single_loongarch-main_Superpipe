`include "my_cpu.vh"
module WB (
    input  wire                         clk,
    input  wire                         reset,

    input  wire                         ME_to_WB_valid,
    output wire                         WB_allow_in,

    //from ME
    input  wire [`ME_to_WB_WIDTH-1:0]   ME_to_WB_BUS,

    //to ID
    output wire [`WB_to_RF_WIDTH-1:0]   WB_to_RF_BUS,

    //to debug
    output wire [31:0]                  debug_wb_pc,
    output wire [ 3:0]                  debug_wb_rf_we,
    output wire [ 4:0]                  debug_wb_rf_wnum,
    output wire [31:0]                  debug_wb_rf_wdata

);

reg     WB_valid;
wire    WB_ReadyGo;

assign WB_ReadyGo = 1'b1;
assign WB_allow_in = !WB_valid || WB_ReadyGo;

reg [`ME_to_WB_WIDTH-1:0] r_ME_to_WB_BUS;

always @(posedge clk) begin
    if(reset)begin
        WB_valid <= 1'b0;
        r_ME_to_WB_BUS <= `ME_to_WB_WIDTH'b0;
    end else if (WB_allow_in) begin
        WB_valid <= ME_to_WB_valid;
    end

    if(ME_to_WB_valid && WB_allow_in)begin
        r_ME_to_WB_BUS <= ME_to_WB_BUS;
    end
end

wire [31:0] pc;
wire        gr_we;
wire [4:0]  dest;
wire [31:0] final_result;

assign {    pc,          //[69:38]   
            gr_we,       //[37:37]
            dest,        //[36:32]
            final_result //[31:0]
        } = r_ME_to_WB_BUS;

wire         rf_we;
wire [4:0]   rf_waddr;
wire [31:0]  rf_wdata;
wire         dest_invalid;

assign dest_invalid     = dest == 5'b0;
assign rf_we    = gr_we && WB_valid && ~dest_invalid;
assign rf_waddr = dest;
assign rf_wdata = final_result;

assign WB_to_RF_BUS = {
                        rf_we,         //[37:37]
                        rf_waddr,      //[36:32]
                        rf_wdata       //[31:0]
                    };

assign debug_wb_pc       = pc;
assign debug_wb_rf_we    = {4{rf_we}};
assign debug_wb_rf_wnum  = dest;
assign debug_wb_rf_wdata = final_result;




endmodule