module FIFO_rptr_empty #(
    parameter ADDR = 10
) (
    input wire rclk                 ,
    input wire rst_n,
    input wire rinc,
    input  wire[ADDR:0] write_ptr,
    output reg [ADDR:0]read_addr,
    output wire[ADDR:0] read_ptr,
    output wire empty
);


    binary_to_gray #(.WIDTH(ADDR+1)) B2G(
        .binary_in(read_addr),
        .gray_out(read_ptr)
    );

    assign empty = (write_ptr == read_ptr);

    always @(posedge rclk or negedge rst_n ) begin
        if (~rst_n)
            read_addr<=0;
        else if (rinc & ~empty)
            read_addr<=read_addr+1'b1;
    end

    
endmodule