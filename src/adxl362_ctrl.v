// adxl362_ctrl.v
// Talks to the ADXL362 accelerometer on the Nexys A7.
// 1. Waits 10 ms after power-up.
// 2. Writes POWER_CTL (reg 0x2D) = 0x02  -> start measuring.
// 3. Every 10 ms reads XDATA (0x08) and YDATA (0x09): 8-bit signed values.
//    At the default +/-2 g range, 1 g is about 64 counts.

module adxl362_ctrl (
    input  wire              clk,
    input  wire              rst,
    output reg signed [7:0]  ax,
    output reg signed [7:0]  ay,
    output wire              sclk,
    output wire              mosi,
    output wire              csn,
    input  wire              miso
);
    reg         start;
    reg  [5:0]  nbits;
    reg  [31:0] txd;
    wire [31:0] rxd;
    wire        busy, done;

    spi_master #(.HALF(50)) spi (
        .clk(clk), .rst(rst), .start(start), .nbits(nbits), .tx(txd),
        .rx(rxd), .busy(busy), .done(done),
        .sclk(sclk), .mosi(mosi), .csn(csn), .miso(miso)
    );

    localparam S_WAIT = 3'd0, S_CFG = 3'd1, S_CFGW = 3'd2, S_RD = 3'd3, S_RDW = 3'd4;

    reg [2:0]  st;
    reg [19:0] t;           // 10 ms timer (1,000,000 cycles)
    reg        configured;

    always @(posedge clk) begin
        start <= 1'b0;
        if (rst) begin
            st         <= S_WAIT;
            t          <= 0;
            configured <= 1'b0;
            ax         <= 0;
            ay         <= 0;
        end else begin
            case (st)
                S_WAIT: if (t == 20'd999_999) begin
                    t  <= 0;
                    st <= configured ? S_RD : S_CFG;
                end else begin
                    t <= t + 1'b1;
                end

                // Write command 0x0A, address 0x2D, value 0x02 (24 bits)
                S_CFG: begin
                    txd   <= 32'h0A2D_0200;
                    nbits <= 6'd24;
                    start <= 1'b1;
                    st    <= S_CFGW;
                end
                S_CFGW: if (done) begin
                    configured <= 1'b1;
                    st         <= S_WAIT;
                end

                // Read command 0x0B, address 0x08, then clock in 2 bytes (32 bits)
                S_RD: begin
                    txd   <= 32'h0B08_0000;
                    nbits <= 6'd32;
                    start <= 1'b1;
                    st    <= S_RDW;
                end
                S_RDW: if (done) begin
                    ax <= rxd[15:8];   // XDATA
                    ay <= rxd[7:0];    // YDATA
                    st <= S_WAIT;
                end

                default: st <= S_WAIT;
            endcase
        end
    end
endmodule
