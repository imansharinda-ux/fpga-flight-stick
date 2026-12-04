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

    wire tick = (cnt == 8'd49);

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
                    csn  <= 1'b0;
                    mosi <= tx[31];
                    busy <= 1'b1;
                    cnt  <= 0;
                    st   <= LEAD;
                end
                LEAD: if (tick) begin
                    sclk <= 1'b1;
                    rx   <= {rx[30:0], miso_sync[1]};
                    st   <= HI;
                end
                HI: if (tick) begin
                    sclk <= 1'b0;
                    sh   <= sh << 1;
                    mosi <= sh[30];
                    left <= left - 1'b1;
                    st   <= (left == 6'd1) ? TAIL : LEAD;
                end
                TAIL: if (tick) begin
                    csn <= 1'b1;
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
