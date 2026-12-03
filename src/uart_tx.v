// uart_tx.v
// Sends one byte over UART: 1 start bit (0), 8 data bits (LSB first), 1 stop bit (1).
// 100 MHz clock / 115200 baud = 868 clock cycles per bit.

module uart_tx #(
    parameter CLKS_PER_BIT = 868
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       start,   // pulse high for 1 clock to send 'data'
    input  wire [7:0] data,
    output reg        tx,      // the serial line (idles high)
    output reg        busy,
    output reg        done     // pulses high for 1 clock when the byte is finished
);
    reg [9:0] shreg;   // {stop, data[7:0], start}
    reg [3:0] bitn;    // which of the 10 bits we are sending
    reg [9:0] cnt;     // counts clock cycles inside one bit

    always @(posedge clk) begin
        done <= 1'b0;
        if (rst) begin
            tx   <= 1'b1;
            busy <= 1'b0;
            cnt  <= 0;
            bitn <= 0;
        end else if (!busy) begin
            tx <= 1'b1;
            if (start) begin
                shreg <= {1'b1, data, 1'b0};
                busy  <= 1'b1;
                bitn  <= 0;
                cnt   <= 0;
            end
        end else begin
            tx <= shreg[0];
            if (cnt == CLKS_PER_BIT - 1) begin
                cnt   <= 0;
                shreg <= {1'b1, shreg[9:1]};   // move to the next bit
                if (bitn == 4'd9) begin
                    busy <= 1'b0;
                    done <= 1'b1;
                end
                bitn <= bitn + 1'b1;
            end else begin
                cnt <= cnt + 1'b1;
            end
        end
    end
endmodule
