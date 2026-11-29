module spi_master (
    input  wire        clk,
    input  wire        rst,
    input  wire        start,
    input  wire [5:0]  nbits,
    input  wire [31:0] tx,
    output reg  [31:0] rx,
    output reg         busy,
    output reg         done,
    output reg         sclk,
    output reg         mosi,
    output reg         csn,
    input  wire        miso
);
endmodule
