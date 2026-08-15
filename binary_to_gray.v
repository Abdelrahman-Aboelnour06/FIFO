module binary_to_gray #(
    parameter WIDTH = 8
) (
    input  wire [WIDTH-1:0] binary_in,
    output wire [WIDTH-1:0] gray_out
);

    assign gray_out[WIDTH-1] = binary_in[WIDTH-1];   // MSB stays the same

    genvar i;
    generate
        for (i = 0; i <= WIDTH-2; i = i + 1) begin : GRAY_BIT
            assign gray_out[i] = binary_in[i+1] ^ binary_in[i];
        end
    endgenerate

endmodule

