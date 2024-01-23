module register #(
    parameter DATA_WIDTH = 16
) (
    input clk,
    input rst_n,
    input cl,
    input ld,
    input [DATA_WIDTH - 1 : 0] in,
    input inc,
    input dec,
    input sr,
    input ir,
    input sl,
    input il,
    output [DATA_WIDTH - 1 : 0] out
);

    reg [DATA_WIDTH - 1 : 0] out_next, out_reg;

    assign out = out_reg;

    always @(*) begin
        out_next = out_reg;
        if(cl) begin
            out_next = {DATA_WIDTH{1'b0}};
        end else if(ld) begin
            out_next = in;
        end else if(inc) begin
            out_next = out_reg + 1;
        end else if(dec) begin
            out_next = out_reg - 1;
        end else if(sr) begin
            out_next = (out_reg >> 1) | (ir << 3);
        end else if(sl) begin
            out_next = (out_reg << 1) | il;
        end
    end

    always @(posedge clk, negedge rst_n) begin
        if(!rst_n) begin
            out_reg <= {DATA_WIDTH{1'b0}};
        end else begin
            out_reg <= out_next;
        end
    end
    
endmodule