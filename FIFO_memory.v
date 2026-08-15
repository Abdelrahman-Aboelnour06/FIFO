module FIFO_memory #(
    parameter WIDTH =16,
    parameter DEPTH =1024,
    localparam ADDR = $clog2(DEPTH)
) (
    input wire wclk ,
    input wire winc,
    input wire wfull,
    input wire[WIDTH-1:0] wdata,
    input  wire [ADDR-1:0] waddr,
    input wire[ADDR-1:0] raddr,
    output wire[WIDTH-1:0] rdata
);

    reg [WIDTH-1:0] mem[DEPTH-1:0];


    assign rdata = mem[raddr];

    always @(posedge wclk) begin
        if (winc && !wfull)
            mem[waddr] <= wdata;
    end

endmodule