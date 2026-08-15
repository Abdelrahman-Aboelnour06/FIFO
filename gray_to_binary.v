
module gray_to_binary #(
    parameter WIDTH = 8
) (
    input  wire [WIDTH-1:0] gray_in,
    output wire [WIDTH-1:0] binary_out
);

    assign binary_out[WIDTH-1] = gray_in[WIDTH-1];   // MSB stays the same

    genvar i;
    generate
        for (i = WIDTH-2; i >= 0; i = i - 1) begin : BINARY_BIT
            assign binary_out[i] = binary_out[i+1] ^ gray_in[i];
        end
    endgenerate

endmodule