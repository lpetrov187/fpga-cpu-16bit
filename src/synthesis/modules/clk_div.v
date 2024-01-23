module clk_div #(
    parameter DIVISOR = 50_000_000
) (
    input clk,
    input rst_n,
    output out
);

    reg [31:0] counter;
    reg divide_clk;

    always @(posedge clk) begin
        if (counter == DIVISOR - 1) begin
            counter <= 0;
            divide_clk <= ~divide_clk;
        end else begin
            counter <= counter + 1;
        end
    end

    assign out = divide_clk;

endmodule