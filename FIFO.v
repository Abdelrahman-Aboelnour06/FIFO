module FIFO #(
    parameter WIDTH =16,
    parameter DEPTH =1024,
    localparam ADDR = $clog2(DEPTH)
) (
    input wire w_clk,
    input wire r_clk,
    input wire w_rst_n,
    input wire r_rst_n,
    input wire w_inc,
    input wire r_inc,
    input  wire[WIDTH-1:0] wr_data,
    output wire[WIDTH-1:0] rd_data,
    output wire full,
    output wire empty   
);
    

    wire[ADDR:0] waddr,raddr,rptr,wptr,rwptr,wrptr;

    FIFO_memory # (
        .WIDTH(WIDTH),
        .DEPTH(DEPTH)
    ) memory (
        .wclk(w_clk),
        .winc(w_inc),
        .wdata(wr_data),
        .wfull(full),
        .waddr(waddr[ADDR-1:0]),
        .raddr(raddr[ADDR-1:0]),
        .rdata(rd_data)
    );

    FIFO_wptr_full #(.ADDR(ADDR)) write_controller(
        .wclk(w_clk),   
        .rst_n(w_rst_n), 
        .winc(w_inc), 
        .read_ptr(wrptr),
        .write_addr(waddr), 
        .write_ptr(wptr), 
        .full(full)
    );


    FIFO_rptr_empty #(.ADDR(ADDR)) read_controller(
        .rclk(r_clk),
        .rst_n(r_rst_n),
        .rinc(r_inc),
        .write_ptr(rwptr),
        .read_addr(raddr),
        .read_ptr(rptr),
        .empty(empty)
    );


    two_ff_sync#(ADDR+1) sync_w2r(
        .clk_dst(r_clk),
        .rst_n(r_rst_n),
        .sig_in(wptr),
        .sig_out(rwptr)
    );


    two_ff_sync #(ADDR+1) sync_r2w(
        .clk_dst(w_clk),
        .rst_n(w_rst_n),
        .sig_in(rptr),
        .sig_out(wrptr)
    );


endmodule