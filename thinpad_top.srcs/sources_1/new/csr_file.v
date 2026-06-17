`include "cpu_defs.vh"

module csr_file(
    input  wire        clk,
    input  wire        reset,

    input  wire [13:0] csr_num,
    input  wire [31:0] csr_wmask,
    input  wire [31:0] csr_wdata,
    input  wire        csr_we,
    output wire [31:0] csr_rdata,

    input  wire        exc_valid,
    input  wire [ 5:0] exc_ecode,
    input  wire [ 8:0] exc_esubcode,
    input  wire [31:0] exc_pc,
    input  wire [31:0] exc_badv,
    input  wire        exc_has_badv,
    output wire [31:0] exc_entry,

    input  wire        ertn_flush,
    output wire [31:0] ertn_pc,

    input  wire        llbit_set,
    input  wire        llbit_clear,
    output wire        llbit,

    output wire        has_int,
    output wire [ 1:0] csr_plv_value,
    output wire [31:0] csr_tid_value
);

reg [31:0] csr_crmd;
reg [31:0] csr_prmd;
reg [31:0] csr_ecfg;
reg [31:0] csr_estat;
reg [31:0] csr_era;
reg [31:0] csr_badv;
reg [31:0] csr_eentry;
reg [31:0] csr_save0;
reg [31:0] csr_save1;
reg [31:0] csr_save2;
reg [31:0] csr_save3;
reg [31:0] csr_tid;
reg [31:0] csr_tcfg;
reg [31:0] timer_cnt;
reg        timer_is;
reg        llbit_r;
reg        llbctl_klo;

wire [31:0] csr_tval = timer_cnt;
wire [31:0] csr_llbctl = {29'b0, llbctl_klo, 1'b0, llbit_r};

wire [31:0] csr_wvalue = (csr_rdata & ~csr_wmask) | (csr_wdata & csr_wmask);
wire [31:0] estat_value = (csr_estat & 32'hffff_f7ff) | {20'b0, timer_is, 11'b0};
wire [12:0] int_pending = estat_value[12:0] & csr_ecfg[12:0];

assign has_int = csr_crmd[2] & (|int_pending);
assign exc_entry = csr_eentry;
assign ertn_pc = csr_era;
assign llbit = llbit_r;
assign csr_plv_value = csr_crmd[1:0];
assign csr_tid_value = csr_tid;

assign csr_rdata = (csr_num == `CSR_CRMD  ) ? csr_crmd :
                   (csr_num == `CSR_PRMD  ) ? csr_prmd :
                   (csr_num == `CSR_ECFG  ) ? csr_ecfg :
                   (csr_num == `CSR_ESTAT ) ? estat_value :
                   (csr_num == `CSR_ERA   ) ? csr_era :
                   (csr_num == `CSR_BADV  ) ? csr_badv :
                   (csr_num == `CSR_EENTRY) ? csr_eentry :
                   (csr_num == `CSR_CPUID ) ? 32'b0 :
                   (csr_num == `CSR_SAVE0 ) ? csr_save0 :
                   (csr_num == `CSR_SAVE1 ) ? csr_save1 :
                   (csr_num == `CSR_SAVE2 ) ? csr_save2 :
                   (csr_num == `CSR_SAVE3 ) ? csr_save3 :
                   (csr_num == `CSR_TID   ) ? csr_tid :
                   (csr_num == `CSR_TCFG  ) ? csr_tcfg :
                   (csr_num == `CSR_TVAL  ) ? csr_tval :
                   (csr_num == `CSR_TICLR ) ? 32'b0 :
                   (csr_num == `CSR_LLBCTL) ? csr_llbctl :
                                              32'b0;

always @(posedge clk) begin
    if (reset) begin
        csr_crmd   <= 32'h0000_0008;
        csr_prmd   <= 32'b0;
        csr_ecfg   <= 32'b0;
        csr_estat  <= 32'b0;
        csr_era    <= 32'b0;
        csr_badv   <= 32'b0;
        csr_eentry <= 32'b0;
        csr_save0  <= 32'b0;
        csr_save1  <= 32'b0;
        csr_save2  <= 32'b0;
        csr_save3  <= 32'b0;
        csr_tid    <= 32'b0;
        csr_tcfg   <= 32'b0;
        timer_cnt  <= 32'hffff_ffff;
        timer_is   <= 1'b0;
        llbit_r    <= 1'b0;
        llbctl_klo <= 1'b0;
    end else begin
        if (csr_tcfg[0]) begin
            if (timer_cnt != 32'b0) begin
                timer_cnt <= timer_cnt - 32'b1;
            end else begin
                timer_is <= 1'b1;
                if (csr_tcfg[1]) begin
                    timer_cnt <= {csr_tcfg[31:2], 2'b0};
                end else begin
                    csr_tcfg[0] <= 1'b0;
                end
            end
        end

        if (llbit_set) begin
            llbit_r <= 1'b1;
        end
        if (llbit_clear) begin
            llbit_r <= 1'b0;
        end

        if (csr_we) begin
            case (csr_num)
                `CSR_CRMD:   csr_crmd   <= (csr_crmd & ~32'h0000_01ff) | (csr_wvalue & 32'h0000_01ff);
                `CSR_PRMD:   csr_prmd   <= (csr_prmd & ~32'h0000_0007) | (csr_wvalue & 32'h0000_0007);
                `CSR_ECFG:   csr_ecfg   <= (csr_ecfg & ~32'h0000_1bff) | (csr_wvalue & 32'h0000_1bff);
                `CSR_ESTAT:  csr_estat  <= (csr_estat & ~32'h0000_0003) | (csr_wvalue & 32'h0000_0003);
                `CSR_ERA:    csr_era    <= csr_wvalue;
                `CSR_BADV:   csr_badv   <= csr_wvalue;
                `CSR_EENTRY: csr_eentry <= csr_wvalue & 32'hffff_ffc0;
                `CSR_SAVE0:  csr_save0  <= csr_wvalue;
                `CSR_SAVE1:  csr_save1  <= csr_wvalue;
                `CSR_SAVE2:  csr_save2  <= csr_wvalue;
                `CSR_SAVE3:  csr_save3  <= csr_wvalue;
                `CSR_TID:    csr_tid    <= csr_wvalue;
                `CSR_TCFG: begin
                    csr_tcfg <= csr_wvalue;
                    if (csr_wvalue[0]) begin
                        timer_cnt <= {csr_wvalue[31:2], 2'b0};
                    end
                end
                `CSR_TICLR: begin
                    if (csr_wvalue[0]) begin
                        timer_is <= 1'b0;
                    end
                end
                `CSR_LLBCTL: begin
                    if (csr_wvalue[1]) begin
                        llbit_r <= 1'b0;
                    end
                    llbctl_klo <= csr_wvalue[2];
                end
            endcase
        end

        if (exc_valid) begin
            csr_prmd[1:0] <= csr_crmd[1:0];
            csr_prmd[2]   <= csr_crmd[2];
            csr_crmd[1:0] <= 2'b00;
            csr_crmd[2]   <= 1'b0;
            csr_era       <= exc_pc;
            csr_estat[21:16]  <= exc_ecode;
            csr_estat[30:22]  <= exc_esubcode;
            if (exc_has_badv) begin
                csr_badv <= exc_badv;
            end
        end

        if (ertn_flush) begin
            csr_crmd[1:0] <= csr_prmd[1:0];
            csr_crmd[2]   <= csr_prmd[2];
            if (!llbctl_klo) begin
                llbit_r <= 1'b0;
            end
            llbctl_klo <= 1'b0;
        end
    end
end

endmodule
