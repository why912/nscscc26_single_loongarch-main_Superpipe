`include "my_cpu.vh"
module ID2 (
    input  wire                 clk,
    input  wire                 reset,

    input  wire                 EX_allow_in,
    input  wire                 ID1_to_ID2_valid,
    output wire                 ID2_allow_in,
    output wire                 ID2_to_EX_valid,

    output wire  [       `BR_WIDTH-1:0] br_bus,
    input  wire [`ID1_to_ID2_WIDTH-1:0]   ID1_to_ID2_BUS,
    output wire [ `ID_to_EX_WIDTH-1:0]  ID2_to_EX_BUS,

    //from EX
    input  wire [`forward_bus_WIDTH-1:0]EX_to_ID_forward_bus, 

    //from ME
    input  wire [`forward_bus_WIDTH-1:0]ME_to_ID_forward_bus,

    //to regfile
    output wire [ 4:0]                  rf_raddr1,
    output wire [ 4:0]                  rf_raddr2,
    input  wire [31:0]                  rf_rdata1,     
    input  wire [31:0]                  rf_rdata2,

    //to btb
    output reg                          operate_en,
    output reg    [31:0]                operate_pc,
    output reg    [ 3:0]                operate_index,
    output reg                          pop_ras,
    output reg                          push_ras,
    output reg                          add_entry,
    output reg                          delete_entry,
    output reg                          pre_error,
    output reg                          pre_right,
    output reg                          target_error,
    output reg                          right_orien,
    output reg    [31:0]                right_target  
);

reg     ID2_valid;
wire    ID2_ReadyGo;

assign ID2_ReadyGo      = ~rf2_forward_stall & ~rf1_forward_stall;
assign ID2_allow_in     = !ID2_valid || (ID2_ReadyGo && EX_allow_in);
assign ID2_to_EX_valid  = ID2_valid && ID2_ReadyGo;

reg [`ID1_to_ID2_WIDTH-1:0] r_ID1_to_ID2_BUS;

always @(posedge clk) begin
    if(reset)begin
        ID2_valid <= 1'b0;
        // r_IF2_to_ID_BUS = `IF2_to_ID_WIDTH'b0;
    end else if(ID2_allow_in)begin
        if(btb_error_flush & EX_allow_in)begin
            ID2_valid <= 1'b0;
        end else begin
           ID2_valid <= ID1_to_ID2_valid;  
        end
       
    end

    if(ID1_to_ID2_valid && ID2_allow_in)begin
         r_ID1_to_ID2_BUS <= ID1_to_ID2_BUS;
    end

end
wire        src_reg_is_rd;
wire        src_reg_is_rj;
wire        src_reg_is_rk;
wire        inst_br_need_reg;
wire        inst_is_br;
wire        ID_Load_op;
wire        ID_Store_op;
wire        mem_is_word;   
wire        mem_is_byte;    
wire        mem_is_half;    
wire        src_is_signed;
wire [15:0] alu_op;
wire [31:0] pc;
wire [31:0] imm;
wire        src1_is_pc;
wire        src2_is_imm;
wire        res_from_mem;
wire        gr_we;
wire [3:0]  mem_we;
wire [4:0]  dest;
wire        inst_b;
wire        inst_bl;
wire        inst_beq;
wire        inst_bne;
wire        inst_blt;
wire        inst_bge;
wire        inst_bltu;
wire        inst_bgeu;
wire        inst_jirl;
wire [15:0] i16;
wire [25:0] i26;
wire        need_si26;
wire [31:0] IF_ret_pc;
wire [3:0]  IF_ret_index;
wire        IF_ret_en;
wire        IF_taken;

assign  {
        IF_ret_pc,       //[201:170]
        IF_ret_index,    //[169:166]
        IF_ret_en,       //[165:165]
        IF_taken,        //[164:164]
        need_si26,       //[163:163]
        i16,             //[162:147]
        i26,             //[146:121]
        inst_b,          //[120:120]
        inst_bl,         //[119:119]
        inst_beq,        //[118:118]
        inst_bne,        //[117:117]
        inst_blt,        //[116:116]
        inst_bge,        //[115:115]
        inst_bltu,       //[114:114]
        inst_bgeu,       //[113:113]
        inst_jirl,       //[112:112]
        src_reg_is_rd,   //[111:111]
        src_reg_is_rj,   //[110:110]
        src_reg_is_rk,   //[109:109]
        rf_raddr1,       //[108:104]
        rf_raddr2,       //[103:99]
        ID_Load_op,      //[98:98]
        ID_Store_op,     //[97:97]   
        mem_is_word,     //[96:96]
        mem_is_byte,     //[95:95]
        mem_is_half,     //[94:94]
        src_is_signed,   //[93:93]
        alu_op,          //[92:77]
        pc,              //[76:45]
        imm,             //[44:13]
        src1_is_pc,      //[12:12]
        src2_is_imm,     //[11:11]
        res_from_mem,    //[10:10]
        gr_we,           //[9:9]
        mem_we,          //[8:5]
        dest             //[4:0]
        } = r_ID1_to_ID2_BUS;



wire        ME_forward_enable;
wire [ 4:0] ME_forward_dest;
wire [31:0] ME_forward_data;
wire        ME_need_stall;
wire        EX_need_stall;
wire        EX_forward_enable;
wire [ 4:0] EX_forward_dest;
wire [31:0] EX_forward_data;
wire        rf1_forward_stall;
wire        rf2_forward_stall;

wire [31:0] rj_br_value;
wire [31:0] rkd_br_value;
wire [31:0] br_offs;
wire [31:0] jirl_offs;

wire [31:0] rj_value;
wire [31:0] rkd_value;

assign br_offs = need_si26 ? {{ 4{i26[25]}}, i26[25:0], 2'b0} :
                             {{14{i16[15]}}, i16[15:0], 2'b0} ;

assign jirl_offs = {{14{i16[15]}}, i16[15:0], 2'b0};


assign {ME_need_stall,
        ME_forward_enable, 
        ME_forward_dest   ,
        ME_forward_data
       } = ME_to_ID_forward_bus;

assign {EX_need_stall,
        EX_forward_enable, 
        EX_forward_dest   ,
        EX_forward_data
       } = EX_to_ID_forward_bus;


assign {rf1_forward_stall, rj_value,rj_br_value} = 
                                        ((rf_raddr1 == EX_forward_dest) && EX_forward_enable && src_reg_is_rj) ? {EX_need_stall | inst_br_need_reg, EX_forward_data,32'b0} :
                                        ((rf_raddr1 == ME_forward_dest) && ME_forward_enable && src_reg_is_rj) ? {ME_need_stall, ME_forward_data,ME_forward_data} :
                                        {1'b0, rf_rdata1,rf_rdata1}; 

assign {rf2_forward_stall, rkd_value,rkd_br_value} = 
                                        ((rf_raddr2 == EX_forward_dest) && EX_forward_enable && (src_reg_is_rd | src_reg_is_rk)) ? {EX_need_stall | inst_br_need_reg, EX_forward_data,32'b0} :
                                        ((rf_raddr2 == ME_forward_dest) && ME_forward_enable && (src_reg_is_rd | src_reg_is_rk)) ? {ME_need_stall, ME_forward_data,ME_forward_data} :
                                        {1'b0, rf_rdata2,rf_rdata2};

wire br_taken;
wire [31:0] br_target;

wire rj_eq_rd;
wire rj_lt_rd;
wire rj_ge_rd;
wire rj_ltu_rd;
wire rj_geu_rd;

assign rj_eq_rd = (rj_br_value == rkd_br_value);
assign rj_lt_rd = $signed(rj_br_value) < $signed(rkd_br_value);
assign rj_ge_rd = ~rj_lt_rd;
assign rj_ltu_rd = rj_br_value < rkd_br_value;
assign rj_geu_rd = ~rj_ltu_rd;


assign br_taken = (   (inst_beq  &&  rj_eq_rd)
                   || (inst_bne  && !rj_eq_rd)
                   || (inst_blt  &&  rj_lt_rd)
                   || (inst_bge  &&  rj_ge_rd)
                   || (inst_bltu &&  rj_ltu_rd)
                   || (inst_bgeu &&  rj_geu_rd)
                   || inst_jirl
                   || inst_bl
                   || inst_b
) && ID2_valid && ID2_ReadyGo;

assign br_target = (inst_beq || inst_bne || inst_blt || inst_bge || inst_bltu || inst_bgeu || inst_bl || inst_b ) ? (pc + br_offs) :
                                                   /*inst_jirl*/ (rj_br_value + jirl_offs);


assign inst_br_need_reg = inst_beq | inst_bne | inst_blt | inst_bge | inst_bltu | inst_bgeu | inst_jirl;
assign inst_is_br = inst_beq   |
                    inst_bne   |
                    inst_blt   |
                    inst_bge   |
                    inst_bltu  |
                    inst_bgeu  |
                    inst_bl    |
                    inst_b     |
                    inst_jirl;


wire         btb_error_flush;
wire  [31:0] btb_error_flush_target;

reg          r_btb_error_flush;
reg  [31:0]  r_btb_error_flush_target;

wire w_add_entry;
wire w_delete_entry;
wire w_pre_error;
wire w_target_error;

assign w_add_entry    = inst_is_br & ~IF_ret_en & br_taken;
assign w_delete_entry = ~inst_is_br & IF_ret_en;
assign w_pre_error    = inst_is_br & IF_ret_en & (IF_taken ^ br_taken);
assign w_target_error = inst_is_br & IF_ret_en & (IF_taken & br_taken) && (IF_ret_pc != br_target);


always @(posedge clk) begin
    if(reset)begin
        operate_en <= 1'b0;
    end else begin
        operate_en      <= ID2_valid & ID2_ReadyGo & EX_allow_in;
        operate_pc      <= pc;
        pop_ras         <= inst_jirl;
        push_ras        <= inst_bl;
        add_entry       <= w_add_entry;
        delete_entry    <= w_delete_entry;
        pre_error       <= w_pre_error;
        target_error    <= w_target_error;
        pre_right       <= inst_is_br & IF_ret_en & ~(IF_taken ^ br_taken);
        right_orien     <= br_taken;
        right_target    <= br_target;
        operate_index   <= IF_ret_index;
    end
end

always @(posedge clk) begin
    if(reset)begin
        r_btb_error_flush <= 1'b0;
        r_btb_error_flush_target <= 32'b0;
    end else begin
        r_btb_error_flush <= btb_error_flush;
        r_btb_error_flush_target <= btb_error_flush_target;
        // br_bus <= {btb_error_flush,btb_error_flush_target};
    end
end

assign btb_error_flush = (w_add_entry | w_delete_entry | w_pre_error | w_target_error) & ID2_valid & ID2_ReadyGo;
assign btb_error_flush_target = br_taken ? br_target : pc + 32'h4;

assign br_bus = {r_btb_error_flush , r_btb_error_flush_target};

assign ID2_to_EX_BUS = { 
                        ID_Load_op,      //[162:162]
                        ID_Store_op,     //[161:161]   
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
                       };

endmodule //ID2
