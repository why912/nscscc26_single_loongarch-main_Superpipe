`include "cpu_defs.vh"

module mycpu_top(
    input  wire         clk,
    input  wire         resetn,

    output wire         inst_sram_req,
    output wire         inst_sram_wr,
    output wire [1:0]   inst_sram_size,
    output wire [31:0]  inst_sram_addr,
    output wire [3:0]   inst_sram_wstrb,
    output wire [31:0]  inst_sram_wdata,
    input  wire         inst_sram_addr_ok,
    input  wire         inst_sram_data_ok,
    input  wire [31:0]  inst_sram_rdata,

    output wire         data_sram_req,
    output wire         data_sram_wr,
    output wire [1:0]   data_sram_size,
    output wire [31:0]  data_sram_addr,
    output wire [3:0]   data_sram_wstrb,
    output wire [31:0]  data_sram_wdata,
    input  wire         data_sram_addr_ok,
    input  wire         data_sram_data_ok,
    input  wire [31:0]  data_sram_rdata,

    output wire [31:0]  debug_wb_pc,
    output wire [ 3:0]  debug_wb_rf_we,
    output wire [ 4:0]  debug_wb_rf_wnum,
    output wire [31:0]  debug_wb_rf_wdata
);

localparam ST_FETCH_REQ  = 4'd0;
localparam ST_FETCH_WAIT = 4'd1;
localparam ST_EXEC       = 4'd2;
localparam ST_MEM_REQ    = 4'd3;
localparam ST_MEM_WAIT   = 4'd4;
localparam ST_COMMIT     = 4'd5;
localparam ST_IDLE_WAIT  = 4'd6;

localparam CSR_OP_NONE = 2'd0;
localparam CSR_OP_WR   = 2'd1;

reg reset;
always @(posedge clk) begin
    reset <= ~resetn;
end

reg [3:0]  state;
reg [31:0] pc;
reg [31:0] inst_r;
reg [31:0] inst_pc_r;
reg [63:0] stable_counter;

reg [31:0] gpr [0:31];
integer gi;

reg        wb_en_r;
reg [ 4:0] wb_addr_r;
reg [31:0] wb_data_r;
reg [31:0] next_pc_r;
reg [31:0] commit_pc_r;

reg        mem_load_r;
reg        mem_ll_r;
reg        mem_sc_r;
reg        mem_signed_r;
reg        mem_byte_r;
reg        mem_half_r;
reg        mem_wr_r;
reg [31:0] mem_addr_r;
reg [ 1:0] mem_size_r;
reg [ 3:0] mem_wstrb_r;
reg [31:0] mem_wdata_r;

reg        csr_we_hold;
reg [13:0] csr_num_hold;
reg [31:0] csr_wmask_hold;
reg [31:0] csr_wdata_hold;

reg        csr_we_pulse;
reg        csr_exc_pulse;
reg [ 5:0] csr_exc_ecode;
reg [ 8:0] csr_exc_esubcode;
reg [31:0] csr_exc_pc;
reg [31:0] csr_exc_badv;
reg        csr_exc_has_badv;
reg        csr_ertn_pulse;
reg        csr_ll_set_pulse;
reg        csr_ll_clear_pulse;

wire [13:0] csr_num_now = inst_r[23:10];
wire [13:0] csr_num_bus = (state == ST_EXEC) ? csr_num_now : csr_num_hold;
wire [31:0] csr_rdata;
wire [31:0] csr_exc_entry;
wire [31:0] csr_ertn_pc;
wire        csr_llbit;
wire        csr_has_int;
wire [ 1:0] csr_plv;
wire [31:0] csr_tid_value;

csr_file u_csr_file(
    .clk          (clk),
    .reset        (reset),
    .csr_num      (csr_num_bus),
    .csr_wmask    (csr_wmask_hold),
    .csr_wdata    (csr_wdata_hold),
    .csr_we       (csr_we_pulse),
    .csr_rdata    (csr_rdata),
    .exc_valid    (csr_exc_pulse),
    .exc_ecode    (csr_exc_ecode),
    .exc_esubcode (csr_exc_esubcode),
    .exc_pc       (csr_exc_pc),
    .exc_badv     (csr_exc_badv),
    .exc_has_badv (csr_exc_has_badv),
    .exc_entry    (csr_exc_entry),
    .ertn_flush   (csr_ertn_pulse),
    .ertn_pc      (csr_ertn_pc),
    .llbit_set    (csr_ll_set_pulse),
    .llbit_clear  (csr_ll_clear_pulse),
    .llbit        (csr_llbit),
    .has_int      (csr_has_int),
    .csr_plv_value(csr_plv),
    .csr_tid_value(csr_tid_value)
);

wire [ 5:0] op_31_26 = inst_r[31:26];
wire [ 3:0] op_25_22 = inst_r[25:22];
wire [ 1:0] op_21_20 = inst_r[21:20];
wire [ 4:0] op_19_15 = inst_r[19:15];
wire [ 4:0] rd       = inst_r[ 4: 0];
wire [ 4:0] rj       = inst_r[ 9: 5];
wire [ 4:0] rk       = inst_r[14:10];
wire [11:0] i12      = inst_r[21:10];
wire [13:0] i14      = inst_r[23:10];
wire [15:0] i16      = inst_r[25:10];
wire [19:0] i20      = inst_r[24: 5];
wire [25:0] i26      = {inst_r[9:0], inst_r[25:10]};

wire [31:0] rj_value = (rj == 5'd0) ? 32'b0 : gpr[rj];
wire [31:0] rk_value = (rk == 5'd0) ? 32'b0 : gpr[rk];
wire [31:0] rd_value = (rd == 5'd0) ? 32'b0 : gpr[rd];
wire [4:0]  rk_shamt = rk_value[4:0];
wire [4:0]  imm_shamt = rk;

wire signed [31:0] rj_signed = rj_value;
wire signed [31:0] rk_signed = rk_value;
wire signed [31:0] rd_signed = rd_value;

wire [31:0] imm_si12 = {{20{i12[11]}}, i12};
wire [31:0] imm_ui12 = {20'b0, i12};
wire [31:0] imm_si14_s2 = {{16{i14[13]}}, i14, 2'b00};
wire [31:0] offs16 = {{14{i16[15]}}, i16, 2'b00};
wire [31:0] offs26 = {{ 4{i26[25]}}, i26, 2'b00};
wire [31:0] seq_pc = inst_pc_r + 32'd4;

wire inst_add_w     = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h00;
wire inst_sub_w     = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h02;
wire inst_slt       = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h04;
wire inst_sltu      = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h05;
wire inst_nor       = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h08;
wire inst_and       = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h09;
wire inst_or        = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h0a;
wire inst_xor       = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h0b;
wire inst_sll_w     = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h0e;
wire inst_srl_w     = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h0f;
wire inst_sra_w     = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h10;
wire inst_mul_w     = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h18;
wire inst_mulh_w    = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h19;
wire inst_mulh_wu   = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h1 && op_19_15 == 5'h1a;
wire inst_div_w     = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h2 && op_19_15 == 5'h00;
wire inst_mod_w     = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h2 && op_19_15 == 5'h01;
wire inst_div_wu    = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h2 && op_19_15 == 5'h02;
wire inst_mod_wu    = op_31_26 == 6'h00 && op_25_22 == 4'h0 && op_21_20 == 2'h2 && op_19_15 == 5'h03;

wire inst_slli_w    = op_31_26 == 6'h00 && op_25_22 == 4'h1 && op_21_20 == 2'h0 && op_19_15 == 5'h01;
wire inst_srli_w    = op_31_26 == 6'h00 && op_25_22 == 4'h1 && op_21_20 == 2'h0 && op_19_15 == 5'h09;
wire inst_srai_w    = op_31_26 == 6'h00 && op_25_22 == 4'h1 && op_21_20 == 2'h0 && op_19_15 == 5'h11;
wire inst_slti      = op_31_26 == 6'h00 && op_25_22 == 4'h8;
wire inst_sltui     = op_31_26 == 6'h00 && op_25_22 == 4'h9;
wire inst_addi_w    = op_31_26 == 6'h00 && op_25_22 == 4'ha;
wire inst_andi      = op_31_26 == 6'h00 && op_25_22 == 4'hd;
wire inst_ori       = op_31_26 == 6'h00 && op_25_22 == 4'he;
wire inst_xori      = op_31_26 == 6'h00 && op_25_22 == 4'hf;

wire inst_ld_b      = op_31_26 == 6'h0a && op_25_22 == 4'h0;
wire inst_ld_h      = op_31_26 == 6'h0a && op_25_22 == 4'h1;
wire inst_ld_w      = op_31_26 == 6'h0a && op_25_22 == 4'h2;
wire inst_st_b      = op_31_26 == 6'h0a && op_25_22 == 4'h4;
wire inst_st_h      = op_31_26 == 6'h0a && op_25_22 == 4'h5;
wire inst_st_w      = op_31_26 == 6'h0a && op_25_22 == 4'h6;
wire inst_ld_bu     = op_31_26 == 6'h0a && op_25_22 == 4'h8;
wire inst_ld_hu     = op_31_26 == 6'h0a && op_25_22 == 4'h9;

wire inst_ll_w      = op_31_26 == 6'h08 && inst_r[25] == 1'b0;
wire inst_sc_w      = op_31_26 == 6'h08 && inst_r[25] == 1'b1;

wire inst_jirl      = op_31_26 == 6'h13;
wire inst_b         = op_31_26 == 6'h14;
wire inst_bl        = op_31_26 == 6'h15;
wire inst_beq       = op_31_26 == 6'h16;
wire inst_bne       = op_31_26 == 6'h17;
wire inst_blt       = op_31_26 == 6'h18;
wire inst_bge       = op_31_26 == 6'h19;
wire inst_bltu      = op_31_26 == 6'h1a;
wire inst_bgeu      = op_31_26 == 6'h1b;
wire inst_lu12i_w   = op_31_26 == 6'h05 && inst_r[25] == 1'b0;
wire inst_pcaddu12i = op_31_26 == 6'h07 && inst_r[25] == 1'b0;

wire inst_csrrd     = inst_r[31:24] == 8'h04 && rj == 5'd0;
wire inst_csrwr     = inst_r[31:24] == 8'h04 && rj == 5'd1;
wire inst_csrxchg   = inst_r[31:24] == 8'h04 && rj != 5'd0 && rj != 5'd1;
wire inst_syscall   = inst_r[31:15] == 17'b00000000001010110;
wire inst_break     = inst_r[31:15] == 17'b00000000001010100;
wire inst_ertn      = inst_r == 32'h0648_3800;
wire inst_idle      = inst_r[31:15] == 17'b00000110010010001;
wire inst_rdcntid_w = inst_r[31:15] == 17'b00000000000000000 && rk == 5'b11000 && rd == 5'd0;
wire inst_rdcntvl_w = inst_r[31:10] == 22'b0000000000000000011000 && rj == 5'd0;
wire inst_rdcntvh_w = inst_r[31:10] == 22'b0000000000000000011001 && rj == 5'd0;
wire inst_dbar      = inst_r[31:15] == 17'b00111000011100100;
wire inst_ibar      = inst_r[31:15] == 17'b00111000011100101;
wire inst_cacop     = inst_r[31:22] == 10'b0000011000;
wire inst_preld     = inst_r[30:22] == 9'b010101011;
wire inst_cpucfg    = inst_r[31:15] == 17'b00000000000000000 && rk == 5'b11011;
wire inst_cacop_priv = inst_cacop && inst_r[4:3] != 2'b10;
wire inst_privileged = inst_csrrd || inst_csrwr || inst_csrxchg ||
                       inst_ertn || inst_idle || inst_cacop_priv;

wire [63:0] mul_signed_full   = rj_signed * rk_signed;
wire [63:0] mul_unsigned_full = rj_value * rk_value;
wire [31:0] div_signed_q = (rk_value == 32'b0) ? 32'b0 : rj_signed / rk_signed;
wire [31:0] div_signed_r = (rk_value == 32'b0) ? 32'b0 : rj_signed % rk_signed;
wire [31:0] div_unsigned_q = (rk_value == 32'b0) ? 32'b0 : rj_value / rk_value;
wire [31:0] div_unsigned_r = (rk_value == 32'b0) ? 32'b0 : rj_value % rk_value;

function [31:0] load_pick;
    input [31:0] word;
    input [1:0]  offset;
    input        is_byte;
    input        is_half;
    input        is_signed;
    reg   [7:0]  b;
    reg   [15:0] h;
    begin
        b = (offset == 2'd0) ? word[ 7: 0] :
            (offset == 2'd1) ? word[15: 8] :
            (offset == 2'd2) ? word[23:16] : word[31:24];
        h = offset[1] ? word[31:16] : word[15:0];
        if (is_byte) begin
            load_pick = is_signed ? {{24{b[7]}}, b} : {24'b0, b};
        end else if (is_half) begin
            load_pick = is_signed ? {{16{h[15]}}, h} : {16'b0, h};
        end else begin
            load_pick = word;
        end
    end
endfunction

function [31:0] store_pick_data;
    input [31:0] data;
    input [1:0]  offset;
    input        is_byte;
    input        is_half;
    begin
        if (is_byte) begin
            store_pick_data = {4{data[7:0]}} << (8 * offset);
        end else if (is_half) begin
            store_pick_data = offset[1] ? {data[15:0], 16'b0} : {16'b0, data[15:0]};
        end else begin
            store_pick_data = data;
        end
    end
endfunction

function [3:0] store_pick_wstrb;
    input [31:0] addr;
    input        is_byte;
    input        is_half;
    begin
        if (is_byte) begin
            store_pick_wstrb = 4'b0001 << addr[1:0];
        end else if (is_half) begin
            store_pick_wstrb = addr[1] ? 4'b1100 : 4'b0011;
        end else begin
            store_pick_wstrb = 4'b1111;
        end
    end
endfunction

function [31:0] cpucfg_value;
    input [31:0] index;
    begin
        case (index)
            32'h0000_0001: cpucfg_value = {12'b0, 8'h1f, 8'h1f, 1'b0, 1'b0, 2'b00};
            32'h0000_0002: cpucfg_value = 32'b0;
            32'h0000_0010: cpucfg_value = 32'b0;
            32'h0000_0011: cpucfg_value = 32'b0;
            32'h0000_0012: cpucfg_value = 32'b0;
            32'h0000_0013: cpucfg_value = 32'b0;
            default:       cpucfg_value = 32'b0;
        endcase
    end
endfunction

task take_exception;
    input [5:0]  ecode;
    input [8:0]  esubcode;
    input [31:0] era;
    input [31:0] badv;
    input        has_badv;
    begin
        csr_exc_pulse     <= 1'b1;
        csr_exc_ecode     <= ecode;
        csr_exc_esubcode  <= esubcode;
        csr_exc_pc        <= era;
        csr_exc_badv      <= badv;
        csr_exc_has_badv  <= has_badv;
        pc                <= csr_exc_entry;
        state             <= ST_FETCH_REQ;
        wb_en_r           <= 1'b0;
        csr_we_hold       <= 1'b0;
    end
endtask

task finish_without_write;
    input [31:0] npc;
    begin
        wb_en_r       <= 1'b0;
        csr_we_hold   <= 1'b0;
        next_pc_r     <= npc;
        commit_pc_r   <= inst_pc_r;
        state         <= ST_COMMIT;
    end
endtask

task finish_with_write;
    input [4:0]  dst;
    input [31:0] data;
    input [31:0] npc;
    begin
        wb_en_r       <= 1'b1;
        wb_addr_r     <= dst;
        wb_data_r     <= data;
        csr_we_hold   <= 1'b0;
        next_pc_r     <= npc;
        commit_pc_r   <= inst_pc_r;
        state         <= ST_COMMIT;
    end
endtask

task begin_mem_access;
    input        is_load;
    input        is_store;
    input        is_ll;
    input        is_sc;
    input        is_byte;
    input        is_half;
    input        is_signed;
    input [31:0] addr;
    input [31:0] store_data;
    input [4:0]  load_dst;
    reg          align_bad;
    reg [3:0]    local_wstrb;
    reg [31:0]   local_wdata;
    begin
        align_bad = ((!is_byte && !is_half) && addr[1:0] != 2'b00) ||
                    (is_half && addr[0] != 1'b0);
        if (align_bad) begin
            take_exception(`ECODE_ALE, 9'b0, inst_pc_r, addr, 1'b1);
        end else if (is_sc && !csr_llbit) begin
            csr_ll_clear_pulse <= 1'b1;
            finish_with_write(load_dst, 32'b0, inst_pc_r + 32'd4);
        end else begin
            local_wstrb = is_store ? store_pick_wstrb(addr, is_byte, is_half) : 4'b0000;
            local_wdata = is_store ? store_pick_data(store_data, addr[1:0], is_byte, is_half) : store_data;

            mem_load_r    <= is_load;
            mem_ll_r      <= is_ll;
            mem_sc_r      <= is_sc;
            mem_signed_r  <= is_signed;
            mem_byte_r    <= is_byte;
            mem_half_r    <= is_half;
            mem_wr_r      <= is_store;
            mem_addr_r    <= addr;
            mem_size_r    <= is_byte ? 2'b00 : is_half ? 2'b01 : 2'b10;
            mem_wstrb_r   <= local_wstrb;
            mem_wdata_r   <= local_wdata;
            wb_en_r       <= is_load || is_sc;
            wb_addr_r     <= load_dst;
            next_pc_r     <= inst_pc_r + 32'd4;
            commit_pc_r   <= inst_pc_r;
            csr_we_hold   <= 1'b0;
            state         <= ST_MEM_REQ;
        end
    end
endtask

reg [31:0] dbg_pc_r;
reg [ 3:0] dbg_we_r;
reg [ 4:0] dbg_wnum_r;
reg [31:0] dbg_wdata_r;

assign debug_wb_pc       = dbg_pc_r;
assign debug_wb_rf_we    = dbg_we_r;
assign debug_wb_rf_wnum  = dbg_wnum_r;
assign debug_wb_rf_wdata = dbg_wdata_r;

assign inst_sram_req   = (state == ST_FETCH_REQ) && !csr_has_int && (pc[1:0] == 2'b00);
assign inst_sram_wr    = 1'b0;
assign inst_sram_size  = 2'b10;
assign inst_sram_addr  = pc;
assign inst_sram_wstrb = 4'b0000;
assign inst_sram_wdata = 32'b0;

assign data_sram_req   = (state == ST_MEM_REQ);
assign data_sram_wr    = mem_wr_r;
assign data_sram_size  = mem_size_r;
assign data_sram_addr  = mem_addr_r;
assign data_sram_wstrb = mem_wstrb_r;
assign data_sram_wdata = mem_wdata_r;

always @(posedge clk) begin
    if (reset) begin
        state <= ST_FETCH_REQ;
        pc <= `CPU_RESET_PC;
        inst_r <= 32'b0;
        inst_pc_r <= `CPU_RESET_PC;
        stable_counter <= 64'b0;
        wb_en_r <= 1'b0;
        wb_addr_r <= 5'b0;
        wb_data_r <= 32'b0;
        next_pc_r <= `CPU_RESET_PC;
        commit_pc_r <= `CPU_RESET_PC;
        mem_load_r <= 1'b0;
        mem_ll_r <= 1'b0;
        mem_sc_r <= 1'b0;
        mem_signed_r <= 1'b0;
        mem_byte_r <= 1'b0;
        mem_half_r <= 1'b0;
        mem_wr_r <= 1'b0;
        mem_addr_r <= 32'b0;
        mem_size_r <= 2'b10;
        mem_wstrb_r <= 4'b0;
        mem_wdata_r <= 32'b0;
        csr_we_hold <= 1'b0;
        csr_num_hold <= 14'b0;
        csr_wmask_hold <= 32'b0;
        csr_wdata_hold <= 32'b0;
        csr_we_pulse <= 1'b0;
        csr_exc_pulse <= 1'b0;
        csr_exc_ecode <= 6'b0;
        csr_exc_esubcode <= 9'b0;
        csr_exc_pc <= 32'b0;
        csr_exc_badv <= 32'b0;
        csr_exc_has_badv <= 1'b0;
        csr_ertn_pulse <= 1'b0;
        csr_ll_set_pulse <= 1'b0;
        csr_ll_clear_pulse <= 1'b0;
        dbg_pc_r <= 32'b0;
        dbg_we_r <= 4'b0;
        dbg_wnum_r <= 5'b0;
        dbg_wdata_r <= 32'b0;
        for (gi = 0; gi < 32; gi = gi + 1) begin
            gpr[gi] <= 32'b0;
        end
    end else begin
        stable_counter <= stable_counter + 64'd1;
        csr_we_pulse <= 1'b0;
        csr_exc_pulse <= 1'b0;
        csr_ertn_pulse <= 1'b0;
        csr_ll_set_pulse <= 1'b0;
        csr_ll_clear_pulse <= 1'b0;
        dbg_we_r <= 4'b0;

        case (state)
            ST_FETCH_REQ: begin
                wb_en_r <= 1'b0;
                csr_we_hold <= 1'b0;
                if (csr_has_int) begin
                    take_exception(`ECODE_INT, 9'b0, pc, 32'b0, 1'b0);
                end else if (pc[1:0] != 2'b00) begin
                    take_exception(`ECODE_ADEF, 9'b0, pc, pc, 1'b1);
                end else if (inst_sram_addr_ok) begin
                    state <= ST_FETCH_WAIT;
                end
            end

            ST_FETCH_WAIT: begin
                if (inst_sram_data_ok) begin
                    inst_r <= inst_sram_rdata;
                    inst_pc_r <= pc;
                    state <= ST_EXEC;
                end
            end

            ST_EXEC: begin
                if (inst_privileged && csr_plv != 2'b00) begin
                    take_exception(`ECODE_IPE, 9'b0, inst_pc_r, 32'b0, 1'b0);
                end else if (inst_syscall) begin
                    take_exception(`ECODE_SYS, 9'b0, inst_pc_r, 32'b0, 1'b0);
                end else if (inst_break) begin
                    take_exception(`ECODE_BRK, 9'b0, inst_pc_r, 32'b0, 1'b0);
                end else if (inst_ertn) begin
                    csr_ertn_pulse <= 1'b1;
                    pc <= csr_ertn_pc;
                    state <= ST_FETCH_REQ;
                end else if (inst_idle) begin
                    state <= ST_IDLE_WAIT;
                end else if (inst_dbar || inst_ibar || inst_cacop || inst_preld) begin
                    finish_without_write(seq_pc);
                end else if (inst_csrrd || inst_csrwr || inst_csrxchg) begin
                    wb_en_r <= 1'b1;
                    wb_addr_r <= rd;
                    wb_data_r <= csr_rdata;
                    csr_we_hold <= inst_csrwr || inst_csrxchg;
                    csr_num_hold <= csr_num_now;
                    csr_wmask_hold <= inst_csrxchg ? rj_value : 32'hffff_ffff;
                    csr_wdata_hold <= rd_value;
                    next_pc_r <= seq_pc;
                    commit_pc_r <= inst_pc_r;
                    state <= ST_COMMIT;
                end else if (inst_rdcntid_w) begin
                    finish_with_write(rj, csr_tid_value, seq_pc);
                end else if (inst_rdcntvl_w) begin
                    finish_with_write(rd, stable_counter[31:0], seq_pc);
                end else if (inst_rdcntvh_w) begin
                    finish_with_write(rd, stable_counter[63:32], seq_pc);
                end else if (inst_cpucfg) begin
                    finish_with_write(rd, cpucfg_value(rj_value), seq_pc);
                end else if (inst_add_w) begin
                    finish_with_write(rd, rj_value + rk_value, seq_pc);
                end else if (inst_sub_w) begin
                    finish_with_write(rd, rj_value - rk_value, seq_pc);
                end else if (inst_slt) begin
                    finish_with_write(rd, {31'b0, rj_signed < rk_signed}, seq_pc);
                end else if (inst_sltu) begin
                    finish_with_write(rd, {31'b0, rj_value < rk_value}, seq_pc);
                end else if (inst_nor) begin
                    finish_with_write(rd, ~(rj_value | rk_value), seq_pc);
                end else if (inst_and) begin
                    finish_with_write(rd, rj_value & rk_value, seq_pc);
                end else if (inst_or) begin
                    finish_with_write(rd, rj_value | rk_value, seq_pc);
                end else if (inst_xor) begin
                    finish_with_write(rd, rj_value ^ rk_value, seq_pc);
                end else if (inst_sll_w) begin
                    finish_with_write(rd, rj_value << rk_shamt, seq_pc);
                end else if (inst_srl_w) begin
                    finish_with_write(rd, rj_value >> rk_shamt, seq_pc);
                end else if (inst_sra_w) begin
                    finish_with_write(rd, rj_signed >>> rk_shamt, seq_pc);
                end else if (inst_mul_w) begin
                    finish_with_write(rd, mul_signed_full[31:0], seq_pc);
                end else if (inst_mulh_w) begin
                    finish_with_write(rd, mul_signed_full[63:32], seq_pc);
                end else if (inst_mulh_wu) begin
                    finish_with_write(rd, mul_unsigned_full[63:32], seq_pc);
                end else if (inst_div_w) begin
                    finish_with_write(rd, div_signed_q, seq_pc);
                end else if (inst_mod_w) begin
                    finish_with_write(rd, div_signed_r, seq_pc);
                end else if (inst_div_wu) begin
                    finish_with_write(rd, div_unsigned_q, seq_pc);
                end else if (inst_mod_wu) begin
                    finish_with_write(rd, div_unsigned_r, seq_pc);
                end else if (inst_slli_w) begin
                    finish_with_write(rd, rj_value << imm_shamt, seq_pc);
                end else if (inst_srli_w) begin
                    finish_with_write(rd, rj_value >> imm_shamt, seq_pc);
                end else if (inst_srai_w) begin
                    finish_with_write(rd, rj_signed >>> imm_shamt, seq_pc);
                end else if (inst_slti) begin
                    finish_with_write(rd, {31'b0, rj_signed < $signed(imm_si12)}, seq_pc);
                end else if (inst_sltui) begin
                    finish_with_write(rd, {31'b0, rj_value < imm_si12}, seq_pc);
                end else if (inst_addi_w) begin
                    finish_with_write(rd, rj_value + imm_si12, seq_pc);
                end else if (inst_andi) begin
                    finish_with_write(rd, rj_value & imm_ui12, seq_pc);
                end else if (inst_ori) begin
                    finish_with_write(rd, rj_value | imm_ui12, seq_pc);
                end else if (inst_xori) begin
                    finish_with_write(rd, rj_value ^ imm_ui12, seq_pc);
                end else if (inst_lu12i_w) begin
                    finish_with_write(rd, {i20, 12'b0}, seq_pc);
                end else if (inst_pcaddu12i) begin
                    finish_with_write(rd, inst_pc_r + {i20, 12'b0}, seq_pc);
                end else if (inst_jirl) begin
                    finish_with_write(rd, seq_pc, rj_value + offs16);
                end else if (inst_bl) begin
                    finish_with_write(5'd1, seq_pc, inst_pc_r + offs26);
                end else if (inst_b) begin
                    finish_without_write(inst_pc_r + offs26);
                end else if (inst_beq) begin
                    finish_without_write((rj_value == rd_value) ? inst_pc_r + offs16 : seq_pc);
                end else if (inst_bne) begin
                    finish_without_write((rj_value != rd_value) ? inst_pc_r + offs16 : seq_pc);
                end else if (inst_blt) begin
                    finish_without_write((rj_signed < rd_signed) ? inst_pc_r + offs16 : seq_pc);
                end else if (inst_bge) begin
                    finish_without_write((rj_signed >= rd_signed) ? inst_pc_r + offs16 : seq_pc);
                end else if (inst_bltu) begin
                    finish_without_write((rj_value < rd_value) ? inst_pc_r + offs16 : seq_pc);
                end else if (inst_bgeu) begin
                    finish_without_write((rj_value >= rd_value) ? inst_pc_r + offs16 : seq_pc);
                end else if (inst_ld_b || inst_ld_bu || inst_ld_h || inst_ld_hu || inst_ld_w) begin
                    begin_mem_access(1'b1, 1'b0, 1'b0, 1'b0,
                                     inst_ld_b || inst_ld_bu,
                                     inst_ld_h || inst_ld_hu,
                                     inst_ld_b || inst_ld_h,
                                     rj_value + imm_si12, 32'b0, rd);
                end else if (inst_st_b || inst_st_h || inst_st_w) begin
                    begin_mem_access(1'b0, 1'b1, 1'b0, 1'b0,
                                     inst_st_b, inst_st_h, 1'b0,
                                     rj_value + imm_si12, rd_value, 5'b0);
                end else if (inst_ll_w) begin
                    begin_mem_access(1'b1, 1'b0, 1'b1, 1'b0,
                                     1'b0, 1'b0, 1'b0,
                                     rj_value + imm_si14_s2, 32'b0, rd);
                end else if (inst_sc_w) begin
                    begin_mem_access(1'b0, 1'b1, 1'b0, 1'b1,
                                     1'b0, 1'b0, 1'b0,
                                     rj_value + imm_si14_s2, rd_value, rd);
                end else begin
                    take_exception(`ECODE_INE, 9'b0, inst_pc_r, 32'b0, 1'b0);
                end
            end

            ST_MEM_REQ: begin
                if (data_sram_addr_ok) begin
                    state <= ST_MEM_WAIT;
                end
            end

            ST_MEM_WAIT: begin
                if (data_sram_data_ok) begin
                    if (mem_load_r) begin
                        wb_data_r <= load_pick(data_sram_rdata, mem_addr_r[1:0],
                                               mem_byte_r, mem_half_r, mem_signed_r);
                    end else if (mem_sc_r) begin
                        wb_data_r <= 32'd1;
                    end
                    state <= ST_COMMIT;
                end
            end

            ST_COMMIT: begin
                if (csr_we_hold) begin
                    csr_we_pulse <= 1'b1;
                end
                if (mem_ll_r) begin
                    csr_ll_set_pulse <= 1'b1;
                end
                if (mem_sc_r) begin
                    csr_ll_clear_pulse <= 1'b1;
                end
                if (wb_en_r && wb_addr_r != 5'd0) begin
                    gpr[wb_addr_r] <= wb_data_r;
                    dbg_we_r <= 4'b1111;
                end else begin
                    dbg_we_r <= 4'b0000;
                end
                dbg_pc_r <= commit_pc_r;
                dbg_wnum_r <= wb_addr_r;
                dbg_wdata_r <= wb_data_r;
                gpr[0] <= 32'b0;
                pc <= next_pc_r;
                mem_ll_r <= 1'b0;
                mem_sc_r <= 1'b0;
                mem_load_r <= 1'b0;
                mem_wr_r <= 1'b0;
                csr_we_hold <= 1'b0;
                state <= ST_FETCH_REQ;
            end

            ST_IDLE_WAIT: begin
                if (csr_has_int) begin
                    take_exception(`ECODE_INT, 9'b0, seq_pc, 32'b0, 1'b0);
                end
            end

            default: begin
                state <= ST_FETCH_REQ;
            end
        endcase
    end
end

endmodule
