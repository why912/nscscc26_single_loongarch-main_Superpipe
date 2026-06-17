`include "my_cpu.vh"
module EX (
    input  wire                          clk,
    input  wire                          reset,

    input  wire                          ID_to_EX_valid,
    input  wire                          ME_allow_in,
    output wire                          EX_allow_in,
    output wire                          EX_to_ME_valid,

    //from ID
    input  wire [   `ID_to_EX_WIDTH-1:0] ID_to_EX_BUS,
    //to ID
    output wire [`forward_bus_WIDTH-1:0] EX_to_ID_forward_bus,
    //to ME
    output wire [   `EX_to_ME_WIDTH-1:0] EX_to_ME_BUS,

    //to sram
    output wire                          data_sram_req,
    output wire                          data_sram_wr,
    output wire [1:0]                    data_sram_size,
    output wire [31:0]                   data_sram_addr,
    output wire [3:0]                    data_sram_wstrb,
    output wire [31:0]                   data_sram_wdata,
    input  wire                          data_sram_addr_ok,

    input  wire                          fifo_wr_en,

    output wire  [31:0]                  mul_src1,
    output wire  [31:0]                  mul_src2,
    output wire                          mul_enable

);

reg     EX_valid;               
wire    EX_ReadyGo;

reg [`ID_to_EX_WIDTH-1:0] r_ID_to_EX_BUS;

assign EX_ReadyGo = (EX_Load_op | EX_Store_op) ? data_sram_addr_ok : 1'b1;
assign EX_allow_in = !EX_valid || EX_ReadyGo && ME_allow_in;
assign EX_to_ME_valid = EX_valid && EX_ReadyGo;

always @(posedge clk) begin
    if(reset)begin
        EX_valid <= 1'b0;
        r_ID_to_EX_BUS <= `ID_to_EX_WIDTH'b0;
    end else if (EX_allow_in) begin
        EX_valid <= ID_to_EX_valid;
    end

    if(EX_allow_in && ID_to_EX_valid)begin
        r_ID_to_EX_BUS <= ID_to_EX_BUS;
    end
end

wire        EX_Load_op;
wire        EX_Store_op;
wire        mem_is_word;   
wire        mem_is_byte;    
wire        mem_is_half;    
wire        src_is_signed;
wire [15:0] alu_op;
wire [31:0] pc;
wire [31:0] imm;
wire [31:0] rj_value;
wire [31:0] rkd_value;
wire        src1_is_pc;
wire        src2_is_imm;
wire        res_from_mem;
wire        gr_we;
wire [3:0]  mem_we;
wire [4:0]  dest;

assign {
        EX_Load_op,      //[162:162]
        EX_Store_op,     //[161:161]
        mem_is_word,     //[160:160]
        mem_is_byte,     //[159:159]
        mem_is_half,     //[158:158]
        src_is_signed,   //[157:157]
        alu_op,          //[156:141]
        pc,              //[140:109]
        imm,             //[108:77]
        rj_value,        //[76:45]
        rkd_value,       //[44:13]
        src1_is_pc,      //[12:12]
        src2_is_imm,     //[11:11]
        res_from_mem,    //[10:10]
        gr_we,           //[9:9]
        mem_we,          //[8:5]
        dest             //[4:0]
        } = r_ID_to_EX_BUS;

wire [31:0] alu_src1;
wire [31:0] alu_src2;
wire [31:0] alu_result;
wire [31:0] final_result;

wire op_mul;
wire op_mulh;
wire op_div;
wire op_mod;

assign op_mul  = alu_op[12];
assign op_mulh = alu_op[13];
assign op_div  = alu_op[14];
assign op_mod  = alu_op[15];

assign alu_src1 = src1_is_pc  ? pc[31:0] : rj_value;
assign alu_src2 = src2_is_imm ? imm : rkd_value;

wire alu_valid = EX_valid;
wire div_en    = alu_valid & (op_div | op_mod);
wire mul_en    = alu_valid & (op_mul | op_mulh);
wire signed [31:0] signed_alu_src1;
wire signed [31:0] signed_alu_src2;
wire [63:0] mul_result;
wire [31:0] div_quotient;
wire [31:0] div_remainder;

assign signed_alu_src1 = alu_src1;
assign signed_alu_src2 = alu_src2;
assign mul_result = src_is_signed ? signed_alu_src1 * signed_alu_src2 : alu_src1 * alu_src2;
assign div_quotient = (alu_src2 == 32'b0) ? 32'b0 :
                      src_is_signed ? signed_alu_src1 / signed_alu_src2 : alu_src1 / alu_src2;
assign div_remainder = (alu_src2 == 32'b0) ? 32'b0 :
                       src_is_signed ? signed_alu_src1 % signed_alu_src2 : alu_src1 % alu_src2;

assign mul_src1 = alu_src1;
assign mul_src2 = alu_src2;
assign mul_enable = 1'b0;

alu_normal u_alu_normal(
    .clk        (clk        ),
    .reset      (reset      ),
    .alu_op     (alu_op     ),
    .alu_src1   (alu_src1   ),
    .alu_src2   (alu_src2   ),
    .alu_result (alu_result )
);


wire [4:0] dest_flag;
wire [1:0] data_sram_offset;


assign data_sram_addr   = {alu_result[31:2],2'b0};
assign data_sram_offset = alu_result [1:0];
assign data_sram_req    = EX_valid & (EX_Load_op | EX_Store_op) & ME_allow_in;

assign data_sram_wr     = |data_sram_wstrb;

assign data_sram_size     = mem_is_byte ? 2'b00 :
                            mem_is_half ? 2'b01 : 2'b10;

assign data_sram_wstrb  = (mem_we == 4'b0001) ? (4'b0001 << data_sram_offset) &{4{EX_valid}} :
                          (mem_we == 4'b0011) ? (4'b0011 << data_sram_offset) &{4{EX_valid}}:
                          mem_we & {4{EX_valid}};


assign data_sram_wdata  = (mem_we == 4'b0001) ? (rkd_value[7:0] << (8 * data_sram_offset)) : 
                          (mem_we == 4'b0011) ? (rkd_value[15:0] << (8 * data_sram_offset)) : 
                          rkd_value;

assign dest_flag = {src_is_signed, mem_is_byte, mem_is_half, data_sram_offset};

assign final_result = op_mul  ? mul_result[31:0]  :
                      op_mulh ? mul_result[63:32] :
                      op_div  ? div_quotient      :
                      op_mod  ? div_remainder     :
                                alu_result;


wire    dest_invalid;
wire    forward_enable;
wire    need_stall;

assign need_stall       = EX_Load_op;
assign dest_invalid     = dest == 5'b0;
assign forward_enable   = gr_we & ~dest_invalid & EX_valid;

assign EX_to_ID_forward_bus = {
                               need_stall ,         //38:38
                               forward_enable ,     //37:37
                               dest        ,        //36:32
                               final_result         //31:0
                              };

assign EX_to_ME_BUS = {
            1'b0,           //[78:78]
            EX_Load_op,     //[77:77]
            EX_Store_op,    //[76:76]
            dest_flag,      //[75:71]
            pc,             //[70:39]
            final_result,   //[38:7]    
            res_from_mem,   //[6:6]
            gr_we,          //[5:5]
            dest            //[4:0]
        };
    
endmodule
