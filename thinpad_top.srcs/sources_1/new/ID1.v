`include "my_cpu.vh"
module ID1 (
    input  wire                         clk,
    input  wire                         reset,

    input  wire                         ID2_allow_in,
    input  wire                         IF_to_ID1_valid,
    output wire                         ID1_to_ID2_valid,
    output wire                         ID1_allow_in,

    input  wire [       `BR_WIDTH-1:0]  br_bus, 

    input  wire [`IF_to_ID_WIDTH-1:0]   IF_to_ID_BUS,
    output wire [ `ID1_to_ID2_WIDTH-1:0]  ID1_to_ID2_BUS
);

reg     ID1_valid;
wire    ID1_ReadyGo;

assign ID1_ReadyGo      = 1'b1;
assign ID1_allow_in     = !ID1_valid || (ID1_ReadyGo && ID2_allow_in);
assign ID1_to_ID2_valid = ID1_valid && ID1_ReadyGo & ~br_taken;

reg [31:0] IF_ret_pc;
reg [3:0]  IF_ret_index;
reg        IF_ret_en;
reg        IF_taken;

reg [31:0] pc;
reg [31:0] inst;

wire        br_taken;
wire [31:0] br_target;

assign {br_taken,br_target} = br_bus;

always @(posedge clk) begin
    if(reset)begin
        ID1_valid <= 1'b0;
    end else if(ID1_allow_in)begin
        ID1_valid <= IF_to_ID1_valid;   
    end

    if(IF_to_ID1_valid && ID1_allow_in)begin
        {IF_ret_pc,
        IF_ret_index,
        IF_ret_en,
        IF_taken,
        pc,
        inst} <= IF_to_ID_BUS;
    end

end


wire        src1_is_pc;
wire        src2_is_imm;
wire        res_from_mem;
wire        dst_is_r1;
wire        gr_we;
wire [3:0]  mem_we;
wire        src_reg_is_rd;
wire        src_reg_is_rj;
wire        src_reg_is_rk;
wire        src_is_signed;
wire        mem_is_byte;
wire        mem_is_half;
wire        mem_is_word;
wire        ID_Load_op;
wire        ID_Store_op;

wire [4: 0] dest;
wire [31:0] rj_value;
wire [31:0] rkd_value;
wire [31:0] imm;
wire [31:0] br_offs;
wire [31:0] jirl_offs;




wire        need_ui5;
wire        need_ui12;
wire        need_si12;
wire        need_si16;
wire        need_si20;
wire        need_si26;
wire        src2_is_4;

wire        inst_add_w;
wire        inst_sub_w;
wire        inst_slt;
wire        inst_sltu;
wire        inst_nor;
wire        inst_and;
wire        inst_or;
wire        inst_xor;
wire        inst_slli_w;
wire        inst_srli_w;
wire        inst_srai_w;
wire        inst_addi_w;
wire        inst_ld_w;
wire        inst_st_w;
wire        inst_jirl;
wire        inst_b;
wire        inst_bl;
wire        inst_beq;
wire        inst_bne;
wire        inst_lu12i_w;
wire        inst_slti;
wire        inst_sltui;
wire        inst_andi;
wire        inst_ori;
wire        inst_xori;
wire        inst_sll_w;
wire        inst_srl_w;
wire        inst_sra_w;
wire        inst_pcaddu12i;
wire        inst_mul_w;
wire        inst_mulh_w;
wire        inst_mulh_wu;
wire        inst_div_w;
wire        inst_div_wu;
wire        inst_mod_w;
wire        inst_mod_wu;
wire        inst_blt;
wire        inst_bltu;
wire        inst_bge;
wire        inst_bgeu;
wire        inst_ld_b;
wire        inst_ld_h;
wire        inst_ld_bu;
wire        inst_ld_hu;
wire        inst_st_b;
wire        inst_st_h;
wire        inst_csrrd;
wire        inst_csrwr;
wire        inst_csrxchg;
wire        inst_syscall;
wire        inst_break;
wire        inst_ertn;
wire        inst_idle;
wire        inst_rdcntid_w;
wire        inst_rdcntvl_w;
wire        inst_rdcntvh_w;
wire        inst_ll_w;
wire        inst_sc_w;
wire        inst_dbar;
wire        inst_ibar;


wire [ 5:0] op_31_26;
wire [ 3:0] op_25_22;
wire [ 1:0] op_21_20;
wire [ 1:0] op_25_24;
wire [ 4:0] op_9_5;
wire [ 4:0] op_4_0;
wire [ 4:0] op_19_15;
wire [ 4:0] op_14_10;
wire [ 4:0] rd;
wire [ 4:0] rj;
wire [ 4:0] rk;
wire [11:0] i12;
wire [19:0] i20;
wire [15:0] i16;
wire [25:0] i26;
wire [13:0] csr_num;
wire [13:0] i14;

wire [63:0] op_31_26_d;
wire [15:0] op_25_22_d;
wire [ 3:0] op_21_20_d;
wire [ 3:0] op_25_24_d;
wire [31:0] op_14_10_d;
wire [31:0] op_19_15_d;
wire [31:0] op_9_5_d;
wire [31:0] op_4_0_d;

assign op_31_26  = inst[31:26];
assign op_25_22  = inst[25:22];
assign op_21_20  = inst[21:20];
assign op_19_15  = inst[19:15];
assign op_14_10  = inst[14:10];
assign op_25_24  = inst[25:24];
assign op_9_5    = inst[ 9: 5];
assign op_4_0    = inst[ 4: 0];

decoder_6_64 u_dec0(.in(op_31_26 ), .out(op_31_26_d ));
decoder_4_16 u_dec1(.in(op_25_22 ), .out(op_25_22_d ));
decoder_2_4  u_dec2(.in(op_21_20 ), .out(op_21_20_d ));
decoder_5_32 u_dec3(.in(op_19_15 ), .out(op_19_15_d ));
decoder_2_4  u_dec4(.in(op_25_24 ), .out(op_25_24_d ));
decoder_5_32 u_dec5(.in(op_9_5   ), .out(op_9_5_d   ));
decoder_5_32 u_dec6(.in(op_14_10 ), .out(op_14_10_d ));
decoder_5_32 u_dec7(.in(op_4_0   ), .out(op_4_0_d   ));

assign rd   = inst[ 4: 0];
assign rj   = inst[ 9: 5];
assign rk   = inst[14:10];

assign i12  = inst[21:10];
assign i20  = inst[24: 5];
assign i16  = inst[25:10];
assign i26  = {inst[ 9: 0], inst[25:10]};
assign i14  = inst[23:10];
assign csr_num = inst[23:10];

assign inst_add_w     = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h00];
assign inst_sub_w     = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h02];
assign inst_slt       = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h04];
assign inst_sltu      = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h05];
assign inst_nor       = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h08];
assign inst_and       = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h09];
assign inst_or        = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h0a];
assign inst_xor       = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h0b];
assign inst_slli_w    = op_31_26_d[6'h00] & op_25_22_d[4'h1] & op_21_20_d[2'h0] & op_19_15_d[5'h01];
assign inst_srli_w    = op_31_26_d[6'h00] & op_25_22_d[4'h1] & op_21_20_d[2'h0] & op_19_15_d[5'h09];
assign inst_srai_w    = op_31_26_d[6'h00] & op_25_22_d[4'h1] & op_21_20_d[2'h0] & op_19_15_d[5'h11];

assign inst_lu12i_w   = op_31_26_d[6'h05] & ~inst[25];
assign inst_pcaddu12i = op_31_26_d[6'h07] & ~inst[25];

assign inst_addi_w    = op_31_26_d[6'h00] & op_25_22_d[4'ha];
assign inst_slti      = op_31_26_d[6'h00] & op_25_22_d[4'h8];
assign inst_sltui     = op_31_26_d[6'h00] & op_25_22_d[4'h9];
assign inst_andi      = op_31_26_d[6'h00] & op_25_22_d[4'hd];
assign inst_ori       = op_31_26_d[6'h00] & op_25_22_d[4'he];
assign inst_xori      = op_31_26_d[6'h00] & op_25_22_d[4'hf];

assign inst_ld_w      = op_31_26_d[6'h0a] & op_25_22_d[4'h2];
assign inst_ld_b      = op_31_26_d[6'h0a] & op_25_22_d[4'h0];
assign inst_ld_h      = op_31_26_d[6'h0a] & op_25_22_d[4'h1];
assign inst_ld_bu     = op_31_26_d[6'h0a] & op_25_22_d[4'h8];
assign inst_ld_hu     = op_31_26_d[6'h0a] & op_25_22_d[4'h9];
assign inst_st_w      = op_31_26_d[6'h0a] & op_25_22_d[4'h6];
assign inst_st_b      = op_31_26_d[6'h0a] & op_25_22_d[4'h4];
assign inst_st_h      = op_31_26_d[6'h0a] & op_25_22_d[4'h5];

assign inst_sll_w     = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h0e];
assign inst_srl_w     = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h0f];
assign inst_sra_w     = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h10];
assign inst_mul_w     = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h18];
assign inst_mulh_w    = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h19];
assign inst_mulh_wu   = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h1] & op_19_15_d[5'h1a];
assign inst_div_w     = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h2] & op_19_15_d[5'h00];
assign inst_mod_w     = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h2] & op_19_15_d[5'h01];
assign inst_div_wu    = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h2] & op_19_15_d[5'h02];
assign inst_mod_wu    = op_31_26_d[6'h00] & op_25_22_d[4'h0] & op_21_20_d[2'h2] & op_19_15_d[5'h03];

assign inst_jirl      = op_31_26_d[6'h13];
assign inst_b         = op_31_26_d[6'h14];
assign inst_bl        = op_31_26_d[6'h15];
assign inst_beq       = op_31_26_d[6'h16];
assign inst_bne       = op_31_26_d[6'h17];
assign inst_blt       = op_31_26_d[6'h18];  
assign inst_bge       = op_31_26_d[6'h19];
assign inst_bltu      = op_31_26_d[6'h1a];
assign inst_bgeu      = op_31_26_d[6'h1b];

assign inst_csrrd     = op_31_26_d[6'h01] & (rj == 5'b00000);
assign inst_csrwr     = op_31_26_d[6'h01] & (rj == 5'b00001);
assign inst_csrxchg   = op_31_26_d[6'h01] & ~(rj == 5'b00000) & ~(rj == 5'b00001);
assign inst_syscall   = inst[31:15] == 17'b00000000001010110;
assign inst_break     = inst[31:15] == 17'b00000000001010100;
assign inst_ertn      = inst == 32'h06483800;
assign inst_idle      = inst[31:15] == 17'b00000110010010001;
assign inst_rdcntid_w = inst[31:15] == 17'b00000000000000000 & inst[14:10] == 5'b11000 & rd == 5'b00000;
assign inst_rdcntvl_w = inst[31:10] == 22'b0000000000000000011000 & rj == 5'b00000;
assign inst_rdcntvh_w = inst[31:10] == 22'b0000000000000000011001 & rj == 5'b00000;
assign inst_ll_w      = op_31_26_d[6'h08] & ~inst[25];
assign inst_sc_w      = op_31_26_d[6'h08] &  inst[25];
assign inst_dbar      = inst[31:15] == 17'b00111000011100100;
assign inst_ibar      = inst[31:15] == 17'b00111000011100101;


wire [`alu_op_Size-1:0] alu_op;

assign alu_op[ 0] = inst_add_w | inst_addi_w | inst_ld_w | inst_st_w |
                     inst_jirl | inst_bl | inst_pcaddu12i | inst_ld_b|
                     inst_ld_bu| inst_ld_h | inst_ld_hu | inst_st_b | inst_st_h |
                     inst_ll_w | inst_sc_w;
assign alu_op[ 1] = inst_sub_w;
assign alu_op[ 2] = inst_slt | inst_slti;
assign alu_op[ 3] = inst_sltu | inst_sltui;
assign alu_op[ 4] = inst_and | inst_andi;
assign alu_op[ 5] = inst_nor;
assign alu_op[ 6] = inst_or | inst_ori;
assign alu_op[ 7] = inst_xor | inst_xori;
assign alu_op[ 8] = inst_slli_w | inst_sll_w;
assign alu_op[ 9] = inst_srli_w | inst_srl_w;
assign alu_op[10] = inst_srai_w | inst_sra_w;
assign alu_op[11] = inst_lu12i_w;
assign alu_op[12] = inst_mul_w ;
assign alu_op[13] = inst_mulh_w | inst_mulh_wu;
assign alu_op[14] = inst_div_w | inst_div_wu;
assign alu_op[15] = inst_mod_w | inst_mod_wu;


assign src_is_signed = inst_mul_w | inst_mulh_w | inst_div_w | inst_mod_w | inst_blt | inst_bge | inst_ld_b | inst_ld_h;

assign need_ui5   =  inst_slli_w | inst_srli_w | inst_srai_w;
assign need_ui12  =  inst_andi | inst_ori | inst_xori;
assign need_si12  =  inst_addi_w | inst_ld_w | inst_st_w | inst_slti | inst_sltui | 
                     inst_ld_b | inst_ld_bu | inst_ld_h | inst_ld_hu | inst_st_b | inst_st_h;
assign need_si16  =  inst_jirl | inst_beq | inst_bne | inst_blt | inst_bltu | inst_bge | inst_bgeu;
assign need_si20  =  inst_lu12i_w | inst_pcaddu12i;
assign need_si26  =  inst_b | inst_bl;
assign src2_is_4  =  inst_jirl | inst_bl;

assign imm = (inst_ll_w | inst_sc_w) ? {{16{i14[13]}}, i14[13:0], 2'b0} :
             src2_is_4 ? 32'h4                      :
             need_si20 ? {i20[19:0], 12'b0}         :
             need_ui5  ? rk                         :
             need_ui12 ? {20'b0,i12[11:0]}          :
/*need_si12*/            {{20{i12[11]}}, i12[11:0]} ;

assign br_offs = need_si26 ? {{ 4{i26[25]}}, i26[25:0], 2'b0} :
                             {{14{i16[15]}}, i16[15:0], 2'b0} ;

assign jirl_offs = {{14{i16[15]}}, i16[15:0], 2'b0};

assign src_reg_is_rd = inst_beq  | inst_bne | inst_st_w | inst_blt  |
                       inst_bltu | inst_bge | inst_bgeu | inst_st_b | inst_st_h |
                       inst_csrwr | inst_sc_w;
assign src_reg_is_rj = ~(inst_b | inst_bl | inst_lu12i_w | inst_csrrd | inst_csrwr |
                         inst_syscall | inst_break | inst_ertn | inst_idle | inst_rdcntvl_w |
                         inst_rdcntvh_w | inst_dbar | inst_ibar);
assign src_reg_is_rk = ~(inst_slli_w | inst_srli_w | inst_srai_w | inst_addi_w  |
                           inst_ld_w | inst_st_w   | inst_jirl   | inst_b       | 
                           inst_bl   | inst_beq    | inst_bne    | inst_lu12i_w |
                           inst_slti | inst_sltui  | inst_andi   | inst_ori     |
                           inst_xori | inst_st_b   | inst_st_h   | inst_blt     |
                           inst_bltu | inst_bge    | inst_bgeu   | inst_csrrd   |
                           inst_csrwr | inst_csrxchg | inst_syscall | inst_break |
                           inst_ertn | inst_idle   | inst_rdcntid_w | inst_rdcntvl_w |
                           inst_rdcntvh_w | inst_ll_w | inst_sc_w | inst_dbar | inst_ibar);

assign src1_is_pc    = inst_jirl | inst_bl | inst_pcaddu12i;
assign src2_is_imm   = inst_slli_w |
                       inst_srli_w |
                       inst_srai_w |
                       inst_addi_w |
                       inst_ld_w   |
                       inst_st_w   |
                       inst_lu12i_w|
                       inst_jirl   |
                       inst_bl     |
                       inst_slti   |
                       inst_sltui  |
                       inst_andi   |
                       inst_ori    |
                       inst_xori   |
                       inst_pcaddu12i|
                       inst_ld_h   |
                       inst_ld_hu  |
                       inst_ld_b   |
                       inst_ld_bu  |
                       inst_st_h   |
                       inst_st_b   |
                       inst_ll_w   |
                       inst_sc_w;

assign res_from_mem  = inst_ld_w | inst_ld_b | inst_ld_bu | inst_ld_h | inst_ld_hu | inst_ll_w;


assign dst_is_r1     = inst_bl;
assign gr_we         = ~inst_st_w & ~inst_beq & ~inst_bne & ~inst_b & ~inst_st_h &
                       ~inst_st_b & ~inst_blt & ~inst_bltu & ~inst_bge & ~inst_bgeu &
                       ~inst_syscall & ~inst_break & ~inst_ertn & ~inst_idle &
                       ~inst_dbar & ~inst_ibar;
assign mem_we        = inst_st_w ? 4'b1111 : 
                       inst_st_b ? 4'b0001 :
                       inst_st_h ? 4'b0011 :
                       inst_sc_w ? 4'b1111 :
                                   4'b0000 ;
assign dest          = dst_is_r1 ? 5'd1 :
                       inst_rdcntid_w ? rj : rd;
assign mem_is_byte   = inst_ld_b | inst_ld_bu | inst_st_b;
assign mem_is_half   = inst_ld_h | inst_ld_hu | inst_st_h;
assign mem_is_word   = inst_ld_w | inst_st_w | inst_ll_w | inst_sc_w;

assign ID_Load_op  = inst_ld_b | inst_ld_bu | inst_ld_h | inst_ld_hu | inst_ld_w | inst_ll_w;
assign ID_Store_op = inst_st_b | inst_st_h | inst_st_w | inst_sc_w;

wire        inst_valid;
wire [2:0]  csr_op;
wire [31:0] csr_wmask;
wire        inst_ertn_op;
wire        inst_syscall_op;
wire        inst_break_op;
wire        inst_idle_op;
wire        inst_ll_op;
wire        inst_sc_op;
wire        inst_counter_op;
wire [1:0]  counter_sel;

assign inst_valid = inst_add_w | inst_sub_w | inst_slt | inst_sltu | inst_nor |
                    inst_and | inst_or | inst_xor | inst_slli_w | inst_srli_w |
                    inst_srai_w | inst_addi_w | inst_ld_w | inst_st_w |
                    inst_jirl | inst_b | inst_bl | inst_beq | inst_bne |
                    inst_lu12i_w | inst_slti | inst_sltui | inst_andi |
                    inst_ori | inst_xori | inst_sll_w | inst_srl_w |
                    inst_sra_w | inst_pcaddu12i | inst_mul_w | inst_mulh_w |
                    inst_mulh_wu | inst_div_w | inst_div_wu | inst_mod_w |
                    inst_mod_wu | inst_blt | inst_bltu | inst_bge | inst_bgeu |
                    inst_ld_b | inst_ld_h | inst_ld_bu | inst_ld_hu |
                    inst_st_b | inst_st_h | inst_csrrd | inst_csrwr |
                    inst_csrxchg | inst_syscall | inst_break | inst_ertn |
                    inst_idle | inst_rdcntid_w | inst_rdcntvl_w | inst_rdcntvh_w |
                    inst_ll_w | inst_sc_w | inst_dbar | inst_ibar;

assign csr_op = inst_csrrd   ? `CSR_OP_RD :
                inst_csrwr   ? `CSR_OP_WR :
                inst_csrxchg ? `CSR_OP_XCHG :
                               `CSR_OP_NONE;
assign csr_wmask = inst_csrxchg ? rj_value : 32'hffff_ffff;
assign inst_ertn_op    = inst_ertn;
assign inst_syscall_op = inst_syscall;
assign inst_break_op   = inst_break;
assign inst_idle_op    = inst_idle;
assign inst_ll_op      = inst_ll_w;
assign inst_sc_op      = inst_sc_w;
assign inst_counter_op = inst_rdcntid_w | inst_rdcntvl_w | inst_rdcntvh_w;
assign counter_sel     = inst_rdcntid_w ? 2'b00 :
                         inst_rdcntvl_w ? 2'b01 :
                         inst_rdcntvh_w ? 2'b10 : 2'b00;

wire [4:0] rf_raddr1;
wire [4:0] rf_raddr2;
wire inst_br_need_reg;
wire inst_is_br;

assign rf_raddr1 = rj;
assign rf_raddr2 = src_reg_is_rd ? rd :rk;



assign ID1_to_ID2_BUS = {
                        csr_op,          //[234:232]
                        csr_num,         //[231:218]
                        csr_wmask,       //[217:186]
                        inst_ertn_op,    //[185:185]
                        inst_syscall_op, //[184:184]
                        inst_break_op,   //[183:183]
                        inst_idle_op,    //[182:182]
                        inst_ll_op,      //[181:181]
                        inst_sc_op,      //[180:180]
                        inst_counter_op, //[179:179]
                        counter_sel,     //[178:177]
                        inst_valid,      //[176:176]
                        inst,            //[175:144]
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
                       };

endmodule //ID1
