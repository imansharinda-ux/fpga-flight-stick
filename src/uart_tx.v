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
                shreg <= {1'b1, shreg[9:1]};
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
