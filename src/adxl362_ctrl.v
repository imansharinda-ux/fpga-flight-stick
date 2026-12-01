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

    spi_master spi (
        .clk(clk), .rst(rst), .start(start), .nbits(nbits), .tx(txd),
        .rx(rxd), .busy(busy), .done(done),
        .sclk(sclk), .mosi(mosi), .csn(csn), .miso(miso)
    );

    localparam S_WAIT = 3'd0, S_CFG = 3'd1, S_CFGW = 3'd2, S_RD = 3'd3, S_RDW = 3'd4;

    reg [2:0]  st;
    reg [19:0] t;
    reg        configured;
endmodule
