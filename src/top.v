// top.v  -  FPGA flight controls for FlightGear (Nexys A7)
//
// Tilt the board  -> aileron (roll) and elevator (pitch)
// BTNU / BTND     -> throttle up / down (0..100), shown as a bar on the 16 LEDs
// SW0             -> flaps   (0 = up, 1 = down)
// SW1             -> landing gear (0 = up, 1 = down)
//
// 30 times a second the board sends one text line over the USB-UART (115200 baud):
//   +012,-005,+080,1,1\n
//   aileron, elevator, throttle, flaps, gear
// FlightGear's "generic protocol" file (fpga_controls.xml) scales these numbers.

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

    // ---------------- 1. Accelerometer ----------------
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

    // ---------------- 2. Throttle buttons ----------------
    reg [1:0] up_s, dn_s;                       // 2-flip-flop synchronisers
    always @(posedge clk) begin
        up_s <= {up_s[0], BTNU};
        dn_s <= {dn_s[0], BTND};
    end

    reg [6:0]  thr;                             // 0..100
    reg [20:0] rep;                             // 20 ms step timer
    always @(posedge clk) begin
        if (rst) begin
            thr <= 0;
            rep <= 0;
        end else if (rep == 21'd1_999_999) begin
            rep <= 0;
            if      (up_s[1] && thr < 7'd100) thr <= thr + 1'b1;
            else if (dn_s[1] && thr > 7'd0)   thr <= thr - 1'b1;
        end else begin
            rep <= rep + 1'b1;
        end
    end

    // Throttle bar on the LEDs
    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : bar
            assign LED[i] = (thr * 16) > (i * 100);
        end
    endgenerate

    // ---------------- 3. Build the text line ----------------
    // Turns a number from -100..100 into 4 characters, e.g. -5 -> "-005"
    function [31:0] to_ascii;
        input signed [8:0] v;
        reg [7:0] m;
        reg [7:0] sgn;
        begin
            if (v < 0) begin sgn = "-"; m = -v; end
            else       begin sgn = "+"; m =  v; end
            to_ascii = {sgn, 8'd48 + m / 100, 8'd48 + (m / 10) % 10, 8'd48 + m % 10};
        end
    endfunction

    // 19 characters = 152 bits. Character 0 is in the top 8 bits.
    wire [151:0] msg = {
        to_ascii({ail[7], ail}), ",",
        to_ascii({elv[7], elv}), ",",
        to_ascii({2'b00, thr}),  ",",
        (SW[0] ? "1" : "0"),     ",",
        (SW[1] ? "1" : "0"),     8'h0A          // newline
    };

    // ---------------- 4. Send it 30 times a second ----------------
    reg        tx_start;
    reg  [7:0] tx_byte;
    wire       tx_busy, tx_done;

    uart_tx #(.CLKS_PER_BIT(868)) uart (
        .clk(clk), .rst(rst), .start(tx_start), .data(tx_byte),
        .tx(UART_RXD_OUT), .busy(tx_busy), .done(tx_done)
    );

    localparam S_IDLE = 2'd0, S_LOAD = 2'd1, S_WT = 2'd2;

    reg [21:0]  fcnt;      // 3,333,333 cycles = 1/30 s
    reg [151:0] frame;     // frozen copy of msg while sending
    reg [4:0]   idx;       // which character (0..18)
    reg [1:0]   sst;

    always @(posedge clk) begin
        tx_start <= 1'b0;
        if (rst) begin
            fcnt <= 0;
            sst  <= S_IDLE;
            idx  <= 0;
        end else begin
            fcnt <= (fcnt == 22'd3_333_332) ? 22'd0 : fcnt + 1'b1;
            case (sst)
                S_IDLE: if (fcnt == 0) begin
                    frame <= msg;
                    idx   <= 0;
                    sst   <= S_LOAD;
                end
                S_LOAD: begin
                    tx_byte  <= frame[151 - idx*8 -: 8];
                    tx_start <= 1'b1;
                    sst      <= S_WT;
                end
                S_WT: if (tx_done) begin
                    if (idx == 5'd18) sst <= S_IDLE;
                    else begin
                        idx <= idx + 1'b1;
                        sst <= S_LOAD;
                    end
                end
                default: sst <= S_IDLE;
            endcase
        end
    end
endmodule
