`timescale 1ns/1ps
module tb_fifo #(parameter WH=4, RH=8);
    logic wr_clk=0, rd_clk=0, reset_n=1, wr_en=0, rd_en=0;
    logic [7:0] wr_data=0;
    wire [7:0] rd_data;
    wire full, empty;
    async_fifo dut (.*);

    // Even half-periods and a 1 ns offset keep scoreboard events distinct.
    always #(WH) wr_clk = ~wr_clk;
    initial begin
        #1;
        forever #(RH) rd_clk = ~rd_clk;
    end

    logic [7:0] expected[$];
    logic [7:0] oldest, previous_data;
    integer writes=0, reads=0, blocked_w=0, blocked_r=0;
    integer seed_w=101, seed_r=303;
    logic checking=0;

    always @(posedge wr_clk) if (checking && wr_en) begin
        if (full === 0) begin
            if (expected.size() >= 16) $fatal(1,"Overflow");
            expected.push_back(wr_data);
            writes++;
        end else if (full === 1) blocked_w++;
        else $fatal(1,"Unknown full flag");
    end

    always @(posedge rd_clk) if (checking && rd_en) begin
        if (empty === 0) begin
            if (!expected.size()) $fatal(1,"Underflow");
            oldest = expected.pop_front();
            reads++;
            #1;
            if (rd_data !== oldest)
                $fatal(1,"Read %0d expected %h got %h",reads,oldest,rd_data);
        end else if (empty === 1) begin
            blocked_r++;
            previous_data = rd_data;
            #1;
            if (rd_data !== previous_data) $fatal(1,"Blocked read changed data");
        end else $fatal(1,"Unknown empty flag");
    end

    task automatic drain;
        @(negedge rd_clk);
        rd_en=1;
        repeat (24) @(negedge rd_clk);
        rd_en=0;
        if (expected.size() || empty !== 1) $fatal(1,"Drain failed");
    endtask

    initial begin
        #200000;
        $fatal(1,"Timeout");
    end

    initial begin
        if ($test$plusargs("wave")) begin
            $dumpfile("results/boundary.vcd");
            $dumpvars(0,tb_fifo);
        end
        #2 reset_n=0;
        #40;
        if (full !== 0 || empty !== 1 || rd_data !== 0) $fatal(1,"Reset failed");
        reset_n=1;
        repeat (4) @(negedge wr_clk);
        repeat (4) @(negedge rd_clk);
        checking=1;
        rd_en=1;
        repeat (3) @(negedge rd_clk);
        rd_en=0;
        if (blocked_r != 3) $fatal(1,"Expected three rejected reads");

        for (integer i=0; i<19; i++) begin
            @(negedge wr_clk);
            wr_en=1;
            wr_data=i;
        end
        @(negedge wr_clk);
        wr_en=0;
        if (writes != 16 || blocked_w != 3 || full !== 1) $fatal(1,"Fill failed");
        drain();
        if (reads != 16) $fatal(1,"Expected 16 reads");
        if ($test$plusargs("wave")) $dumpoff;

        fork
            begin
                repeat (2000) begin
                    @(negedge wr_clk);
                    wr_en=($urandom(seed_w)%100 < 75);
                    wr_data=$urandom(seed_w);
                end
                @(negedge wr_clk);
                wr_en=0;
            end
            begin
                repeat (2000) begin
                    @(negedge rd_clk);
                    rd_en=($urandom(seed_r)%100 < 70);
                end
                @(negedge rd_clk);
                rd_en=0;
            end
        join
        drain();
        repeat (5) @(negedge wr_clk);
        if (writes != reads || reads < 128 || full !== 0) $fatal(1,"Final check failed");
        $display("PASS write/read periods %0d/%0d ns, writes=%0d reads=%0d blocked writes=%0d blocked reads=%0d",2*WH,2*RH,writes,reads,blocked_w,blocked_r);
        $finish;
    end
endmodule
