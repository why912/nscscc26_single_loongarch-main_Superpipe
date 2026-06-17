module uart_ctrl #(
    parameter ClkFrequency = 50000000
) (
    input  wire       clk,
    input  wire       reset,

    input  wire       uart_req,
    input  wire       uart_addr,
    input  wire       uart_wr,
    input  wire [7:0] uart_wdata,

    output reg  [7:0] uart_rdata,
    output reg        uart_data_ok,

    input  wire       rxd,
    output wire       txd
);

localparam S_IDLE      = 2'd0;
localparam S_WRITE_ARM = 2'd1;
localparam S_RESP      = 2'd2;

reg [1:0] state;
reg [7:0] tx_byte;
reg       tx_start;

wire [7:0] rx_byte;
wire       rx_ready;
wire       tx_busy;
reg        rx_clear;
reg [7:0]  rx_hold;
reg        rx_valid;

wire [7:0] status_value = {6'b0, rx_valid, ~tx_busy};
wire req_data_reg = !uart_addr;
wire req_stat_reg =  uart_addr;

always @(posedge clk) begin
    if (reset) begin
        state <= S_IDLE;
        tx_byte <= 8'b0;
        tx_start <= 1'b0;
        rx_clear <= 1'b0;
        rx_hold <= 8'b0;
        rx_valid <= 1'b0;
        uart_rdata <= 8'b0;
        uart_data_ok <= 1'b0;
    end else begin
        tx_start <= 1'b0;
        rx_clear <= 1'b0;
        uart_data_ok <= 1'b0;

        if (rx_ready) begin
            rx_hold <= rx_byte;
            rx_valid <= 1'b1;
            rx_clear <= 1'b1;
        end

        case (state)
            S_IDLE: begin
                if (uart_req && !uart_wr && req_stat_reg) begin
                    uart_rdata <= status_value;
                    uart_data_ok <= 1'b1;
                    state <= S_RESP;
                end else if (uart_req && !uart_wr && req_data_reg) begin
                    uart_rdata <= rx_hold;
                    uart_data_ok <= 1'b1;
                    if (rx_valid) begin
                        rx_valid <= 1'b0;
                    end
                    state <= S_RESP;
                end else if (uart_req && uart_wr && req_data_reg && !tx_busy) begin
                    tx_byte <= uart_wdata;
                    tx_start <= 1'b1;
                    uart_data_ok <= 1'b1;
                    state <= S_WRITE_ARM;
                end else if (uart_req && uart_wr && req_stat_reg) begin
                    uart_data_ok <= 1'b1;
                    state <= S_RESP;
                end
            end

            S_WRITE_ARM: begin
                state <= S_IDLE;
            end

            S_RESP: begin
                state <= S_IDLE;
            end

            default: begin
                state <= S_IDLE;
            end
        endcase
    end
end

async_receiver #(
    .ClkFrequency(ClkFrequency),
    .Baud(9600)
) u_rx(
    .clk           (clk),
    .RxD           (rxd),
    .RxD_data_ready(rx_ready),
    .RxD_clear     (rx_clear),
    .RxD_data      (rx_byte)
);

async_transmitter #(
    .ClkFrequency(ClkFrequency),
    .Baud(9600)
) u_tx(
    .clk      (clk),
    .TxD      (txd),
    .TxD_busy (tx_busy),
    .TxD_start(tx_start),
    .TxD_data (tx_byte)
);

endmodule
