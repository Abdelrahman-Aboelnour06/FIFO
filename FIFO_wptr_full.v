module FIFO_wptr_full #(
    parameter ADDR = 10
) (
    input wire wclk                 ,      
    input wire rst_n,
    input wire winc,
    input wire[ADDR:0] read_ptr,
    output reg[ADDR:0] write_addr,
    output wire [ADDR:0] write_ptr,
    output wire full
);


    binary_to_gray #(.WIDTH(ADDR+1)) B2G(
        .binary_in(write_addr),
        .gray_out(write_ptr)
    );
    
    assign full = (write_ptr[ADDR:ADDR-1] == ~read_ptr[ADDR:ADDR-1]) &&
              (write_ptr[ADDR-2:0]    == read_ptr[ADDR-2:0]);

    always @(posedge wclk or negedge rst_n) begin
        if (~rst_n)
            write_addr<=0;
        else if (winc & ~full)
            write_addr<=write_addr+1'b1;
    end


    
endmodule