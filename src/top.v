module top (
    input  wire        CLK100MHZ,
    input  wire        CPU_RESETN,     // red reset button, active low
    input  wire [1:0]  SW,
    input  wire        BTNU,
    input  wire        BTND,
    output wire [15:0] LED,
    output wire        UART_RXD_OUT,   // FPGA -> PC
    output wire        ACL_SCLK,
    output wire        ACL_MOSI,
    output wire        ACL_CSN,
    input  wire        ACL_MISO
);
    wire clk = CLK100MHZ;
    wire rst = ~CPU_RESETN;

    wire signed [7:0] ax, ay;

    adxl362_ctrl acc (
        .clk(clk), .rst(rst), .ax(ax), .ay(ay),
        .sclk(ACL_SCLK), .mosi(ACL_MOSI), .csn(ACL_CSN), .miso(ACL_MISO)
    );

    // Limit tilt to +/-32 (about 30 degrees = full stick) and ignore tiny wobbles.
    function signed [7:0] shape;
        input signed [7:0] v;
        begin
            if      (v >  8'sd32)                 shape =  8'sd32;
            else if (v < -8'sd32)                 shape = -8'sd32;
            else if (v > -8'sd4 && v < 8'sd4)     shape =  8'sd0;
            else                                  shape =  v;
        end
    endfunction

    wire signed [7:0] ail = shape(ax);
    wire signed [7:0] elv = shape(ay);
endmodule
