module uart_tx #(
    parameter CLKS_PER_BIT = 868
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire [7:0] data,
    output reg        tx,
    output reg        busy,
    output reg        done
);
    reg [9:0] shreg;
    reg [3:0] bitn;
    reg [9:0] cnt;

    always @(posedge clk) begin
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
        end
    end
endmodule
