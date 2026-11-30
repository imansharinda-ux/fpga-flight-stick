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
endmodule
