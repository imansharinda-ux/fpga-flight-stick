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
    localparam IDLE = 3'd0, LEAD = 3'd1, HI = 3'd2, TAIL = 3'd3, GAP = 3'd4;

    reg [2:0]  st;
    reg [7:0]  cnt;
    reg [31:0] sh;
    reg [5:0]  left;
    reg [1:0]  miso_sync;

    always @(posedge clk) miso_sync <= {miso_sync[0], miso};

endmodule
