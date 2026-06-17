`include "my_cpu.vh"
module ME (
    input  wire                         clk,
    input  wire                         reset,

    input  wire                         EX_to_ME_valid,
    input  wire                         WB_allow_in,
    output wire                         ME_allow_in,
    output wire                         ME_to_WB_valid,

    //to WB
    output wire [  `ME_to_WB_WIDTH-1:0] ME_to_WB_BUS,

    //from EX
    input  wire [  `EX_to_ME_WIDTH-1:0] EX_to_ME_BUS,

    //to ID
    output wire [`forward_bus_WIDTH-1:0]ME_to_ID_forward_bus,

    input  wire [                 31:0] data_sram_rdata,
    input  wire                         data_sram_data_ok,

    input  wire [63:0]                  mul_res,
    input  wire                         mul_valid
);

reg     ME_valid;
wire    ME_ReadyGo;

assign ME_ReadyGo = ME_Load_op ? data_sram_data_ok :
                    mul_en  ?  mul_valid : 1'b1;
assign ME_allow_in = !ME_valid || ME_ReadyGo && WB_allow_in;
assign ME_to_WB_valid = ME_valid && ME_ReadyGo;

reg [`EX_to_ME_WIDTH-1:0] r_EX_to_ME_BUS;

always @(posedge clk) begin
    if(reset)begin
        ME_valid <= 1'b0;
        r_EX_to_ME_BUS <= `EX_to_ME_WIDTH'b0;
    end else if (ME_allow_in) begin
        ME_valid <= EX_to_ME_valid;
    end

    if(EX_to_ME_valid && ME_allow_in)begin
        r_EX_to_ME_BUS <= EX_to_ME_BUS;
    end

end

wire        ME_Load_op;
wire        ME_Store_op;
wire [4:0]  dest_flag;
wire [31:0] pc;
wire [31:0] EX_result;
wire        res_from_mem;
wire        gr_we;
wire [4:0]  ME_dest;
wire        mul_en;

assign {
            mul_en,
            ME_Load_op,     //[77:77]
            ME_Store_op,    //[76:76]
            dest_flag,      //[75:71]
            pc,             //[70:39]
            EX_result,      //[38:7]    
            res_from_mem,   //[6:6]
            gr_we,          //[5:5]
            ME_dest            //[4:0]
        } = r_EX_to_ME_BUS;

wire [31:0] mem_result;
wire [31:0] final_result;

/* 
    read byte:
    x1000 => [7:0]
    x1001 => [15:8]
    x1010 => [23:16]
    x1011 => [31:24]
    read half
    x0100 => [15:0]
    x0110 => [31:16]
    read full
    00000 => [31:0]
*/

assign mem_result   = (dest_flag == 5'b11000) ? {{24{data_sram_rdata[7]}},data_sram_rdata[7:0]}:
                      (dest_flag == 5'b01000) ? {24'b0,data_sram_rdata[7:0]}:

                      (dest_flag == 5'b11001) ? {{24{data_sram_rdata[15]}},data_sram_rdata[15:8]}:
                      (dest_flag == 5'b01001) ? {24'b0,data_sram_rdata[15:8]}:

                      (dest_flag == 5'b11010) ? {{24{data_sram_rdata[23]}},data_sram_rdata[23:16]}:
                      (dest_flag == 5'b01010) ? {24'b0,data_sram_rdata[23:16]}:

                      (dest_flag == 5'b11011) ? {{24{data_sram_rdata[31]}},data_sram_rdata[31:24]}:
                      (dest_flag == 5'b01011) ? {24'b0,data_sram_rdata[31:24]}:
                      
                      (dest_flag == 5'b10100) ? {{16{data_sram_rdata[15]}},data_sram_rdata[15:0]}:
                      (dest_flag == 5'b00100) ? {16'b0,data_sram_rdata[15:0]}:

                      (dest_flag == 5'b10110) ? {{16{data_sram_rdata[31]}},data_sram_rdata[31:16]}:
                      (dest_flag == 5'b00110) ? {16'b0,data_sram_rdata[31:16]}:

                      /*dest_flag == 5'b00000*/ data_sram_rdata;

assign final_result = res_from_mem ? mem_result : 
                      mul_en ? mul_res[31:0] : EX_result;


wire    dest_invalid;
wire    forward_enable;
wire    need_stall;

assign need_stall       = ME_Load_op & !ME_to_WB_valid;
assign dest_invalid     = ME_dest == 5'b0;
assign forward_enable   = gr_we & ~dest_invalid & ME_valid;

assign ME_to_ID_forward_bus = {
                               need_stall ,         //38:38
                               forward_enable ,     //37:37
                               ME_dest        ,     //36:32
                               final_result         //31:0
                              };

assign ME_to_WB_BUS = {
            pc,          //[69:38]   
            gr_we,       //[37:37]
            ME_dest,        //[36:32]
            final_result //[31:0]
        };
    
endmodule