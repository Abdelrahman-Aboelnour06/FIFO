module two_ff_sync #(
    parameter WIDTH = 10
) (
    input  wire clk_dst,
    input  wire rst_n,
    input  wire[WIDTH-1:0] sig_in,    
    output wire[WIDTH-1:0] sig_out    
);

    reg[WIDTH-1:0] q1, q2;
    genvar i;
    generate
        for (i=0;i<WIDTH;i=i+1) begin
            always @(posedge clk_dst or negedge rst_n) begin
                 if (!rst_n) begin
                     q1[i] <= 1'b0;
                     q2[i] <= 1'b0;
                 end else begin
                     q1[i] <= sig_in[i];
                     q2[i] <= q1[i];
                 end
             end
        end
    endgenerate

    assign sig_out = q2;

endmodule 