module div_top (
    input  wire        clk,
    input  wire        reset,
    input  wire [31:0] src1,
    input  wire [31:0] src2,
    input  wire        src_is_signed,
    input  wire        div_en,
    output reg  [63:0] div_result,
    output reg         divres_valid
);

wire signed [31:0] s_src1 = src1;
wire signed [31:0] s_src2 = src2;
wire [31:0] quotient = (src2 == 32'b0) ? 32'b0 :
                       src_is_signed ? s_src1 / s_src2 : src1 / src2;
wire [31:0] remainder = (src2 == 32'b0) ? 32'b0 :
                        src_is_signed ? s_src1 % s_src2 : src1 % src2;

always @(posedge clk) begin
    if (reset) begin
        div_result <= 64'b0;
        divres_valid <= 1'b0;
    end else begin
        divres_valid <= div_en;
        if (div_en) begin
            div_result <= {remainder, quotient};
        end
    end
end

endmodule

module div_signed (
    input  wire        clk,
    input  wire        reset,
    input  wire [31:0] src1,
    input  wire [31:0] src2,
    input  wire        div_en,
    output reg  [63:0] div_result,
    output reg         divres_valid
);

wire signed [31:0] s_src1 = src1;
wire signed [31:0] s_src2 = src2;
wire [31:0] quotient = (src2 == 32'b0) ? 32'b0 : s_src1 / s_src2;
wire [31:0] remainder = (src2 == 32'b0) ? 32'b0 : s_src1 % s_src2;

always @(posedge clk) begin
    if (reset) begin
        div_result <= 64'b0;
        divres_valid <= 1'b0;
    end else begin
        divres_valid <= div_en;
        if (div_en) begin
            div_result <= {remainder, quotient};
        end
    end
end

endmodule

module div_unsigned (
    input  wire        clk,
    input  wire        reset,
    input  wire [31:0] src1,
    input  wire [31:0] src2,
    input  wire        div_en,
    output reg  [63:0] div_result,
    output reg         divres_valid
);

wire [31:0] quotient = (src2 == 32'b0) ? 32'b0 : src1 / src2;
wire [31:0] remainder = (src2 == 32'b0) ? 32'b0 : src1 % src2;

always @(posedge clk) begin
    if (reset) begin
        div_result <= 64'b0;
        divres_valid <= 1'b0;
    end else begin
        divres_valid <= div_en;
        if (div_en) begin
            div_result <= {remainder, quotient};
        end
    end
end

endmodule
