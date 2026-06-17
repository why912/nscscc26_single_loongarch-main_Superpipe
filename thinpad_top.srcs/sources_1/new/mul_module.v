module mul_top (
    input  wire         clk,
    input  wire         reset,
    input  wire [31:0]  src1,
    input  wire [31:0]  src2,
    input  wire         mul_en,
    input  wire         src_is_signed,
    output reg          mul_valid,
    output reg  [63:0]  mul_res
);

always @(posedge clk) begin
    if (reset) begin
        mul_valid <= 1'b0;
        mul_res <= 64'b0;
    end else begin
        mul_valid <= mul_en;
        if (mul_en) begin
            mul_res <= src_is_signed ? $signed(src1) * $signed(src2) : src1 * src2;
        end
    end
end

endmodule

module mul_signed (
    input  wire         clk,
    input  wire         reset,
    input  wire [31:0]  src1,
    input  wire [31:0]  src2,
    input  wire         mul_en,
    output reg          mul_valid,
    output reg  [63:0]  mul_res
);

always @(posedge clk) begin
    if (reset) begin
        mul_valid <= 1'b0;
        mul_res <= 64'b0;
    end else begin
        mul_valid <= mul_en;
        if (mul_en) begin
            mul_res <= $signed(src1) * $signed(src2);
        end
    end
end

endmodule

module mul_unsigned (
    input  wire         clk,
    input  wire         reset,
    input  wire [31:0]  src1,
    input  wire [31:0]  src2,
    input  wire         mul_en,
    output reg          mul_valid,
    output reg  [63:0]  mul_res
);

always @(posedge clk) begin
    if (reset) begin
        mul_valid <= 1'b0;
        mul_res <= 64'b0;
    end else begin
        mul_valid <= mul_en;
        if (mul_en) begin
            mul_res <= src1 * src2;
        end
    end
end

endmodule
