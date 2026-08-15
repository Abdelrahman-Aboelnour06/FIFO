module FIFO_tb();
    localparam WIDTH =16;
    localparam DEPTH = 8;



    reg            r_clk;
    reg            w_clk;
    reg            w_rst_n;
    reg            r_rst_n;
    reg            w_inc;
    reg            r_inc;
    reg [WIDTH-1:0] wr_data;
    wire[WIDTH-1:0] rd_data;
    wire            full;
    wire            empty ;

    FIFO #(
        .WIDTH(WIDTH),
        .DEPTH(DEPTH)   
        )DUT (
            .w_clk(w_clk),
            .r_clk(r_clk),
            .w_rst_n(w_rst_n),
            .r_rst_n(r_rst_n),
            .w_inc(w_inc),
            .r_inc(r_inc),
            .wr_data(wr_data),
            .rd_data(rd_data),
            .full(full),
            .empty(empty)   
        );



        initial begin
            w_clk = 0;
            forever #2 w_clk = ~w_clk;
        end

        initial begin
            r_clk = 0;
            forever #5 r_clk = ~r_clk;
        end


        initial begin
            wr_data =0;
            w_inc   =0;
            r_inc   =0;
            

            w_rst_n =0;
            r_rst_n =0;

            @(negedge r_clk);
            @(negedge r_clk);

            r_rst_n = 1;
            w_rst_n =1;
            w_inc   =1;
        
            repeat(10) begin
                wr_data = $random;
                @(negedge w_clk);
            end

            w_inc    =0;
            r_inc    =1;

            repeat(10) begin
                @(negedge r_clk);
            end

            w_inc    =1;

            repeat (16) begin
                wr_data = $random;
                #10;
            end
            $stop;
        end
            
endmodule