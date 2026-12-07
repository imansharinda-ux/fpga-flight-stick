// spi_master.v
// SPI mode 0 (clock idles low, data sampled on the rising edge), MSB first.
// Sends 'nbits' bits from the top of 'tx' and collects the same number of bits into 'rx'.
// HALF = clock cycles per half SCLK period. 100 MHz / (2*50) = 1 MHz SCLK.

module spi_master #(
    parameter HALF = 50
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        start,   // pulse high for 1 clock to begin
    input  wire [5:0]  nbits,   // how many bits in this transfer (24 or 32 here)
    input  wire [31:0] tx,      // bits to send, starting from bit 31
    output reg  [31:0] rx,      // bits received (last bit received ends up in rx[0])
    output reg         busy,
    output reg         done,    // pulses high for 1 clock at the end
    output reg         sclk,
    output reg         mosi,
    output reg         csn,     // chip select, active low
    input  wire        miso
);
    localparam IDLE = 3'd0, LEAD = 3'd1, HI = 3'd2, TAIL = 3'd3, GAP = 3'd4;

    reg [2:0]  st;
    reg [7:0]  cnt;
    reg [31:0] sh;
    reg [5:0]  left;
    reg [1:0]  miso_sync;           // 2 flip-flops to safely bring MISO into our clock

    wire tick = (cnt == HALF - 1);  // half an SCLK period has passed

    always @(posedge clk) miso_sync <= {miso_sync[0], miso};

    always @(posedge clk) begin
        done <= 1'b0;
        if (rst) begin
            st   <= IDLE;
            csn  <= 1'b1;
            sclk <= 1'b0;
            mosi <= 1'b0;
            busy <= 1'b0;
            cnt  <= 0;
        end else begin
            if (st != IDLE) cnt <= tick ? 8'd0 : cnt + 1'b1;

            case (st)
                IDLE: if (start) begin
                    sh   <= tx;
                    left <= nbits;
                    rx   <= 32'd0;
                    csn  <= 1'b0;        // select the chip
                    mosi <= tx[31];      // first bit ready before the first rising edge
                    busy <= 1'b1;
                    cnt  <= 0;
                    st   <= LEAD;
                end
                LEAD: if (tick) begin    // rising edge: read one bit
                    sclk <= 1'b1;
                    rx   <= {rx[30:0], miso_sync[1]};
                    st   <= HI;
                end
                HI: if (tick) begin      // falling edge: put out the next bit
                    sclk <= 1'b0;
                    sh   <= sh << 1;
                    mosi <= sh[30];
                    left <= left - 1'b1;
                    st   <= (left == 6'd1) ? TAIL : LEAD;
                end
                TAIL: if (tick) begin
                    csn <= 1'b1;         // deselect the chip
                    st  <= GAP;
                end
                GAP: if (tick) begin
                    busy <= 1'b0;
                    done <= 1'b1;
                    st   <= IDLE;
                end
                default: st <= IDLE;
            endcase
        end
    end
endmodule
