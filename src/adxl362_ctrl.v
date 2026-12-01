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
endmodule
