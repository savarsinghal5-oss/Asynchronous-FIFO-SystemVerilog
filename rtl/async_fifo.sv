`timescale 1ns/1ps
module async_fifo (
    input logic wr_clk, rd_clk, reset_n,
    input logic wr_en, rd_en,
    input logic [7:0] wr_data,
    output logic [7:0] rd_data,
    output logic full, empty
);
    logic [7:0] memory [0:15];
    logic [4:0] wr_bin, rd_bin, wr_gray, rd_gray;
    (* ASYNC_REG = "TRUE" *) logic [4:0] rd_meta, rd_sync, wr_meta, wr_sync;
    (* ASYNC_REG = "TRUE" *) logic [1:0] wr_release, rd_release;

    // Assert reset immediately and release it locally after two clock edges.
    always_ff @(posedge wr_clk or negedge reset_n)
        if (!reset_n) wr_release <= 0;
        else wr_release <= {wr_release[0], 1'b1};

    always_ff @(posedge rd_clk or negedge reset_n)
        if (!reset_n) rd_release <= 0;
        else rd_release <= {rd_release[0], 1'b1};

    wire wr_ready = wr_release[1];
    wire rd_ready = rd_release[1];
    wire push = wr_ready && wr_en && !full;
    wire pop = rd_ready && rd_en && !empty;
    wire [4:0] wr_next = wr_bin + push;
    wire [4:0] rd_next = rd_bin + pop;
    wire [4:0] wr_gray_next = wr_next ^ (wr_next >> 1);
    wire [4:0] rd_gray_next = rd_next ^ (rd_next >> 1);

    always_ff @(posedge wr_clk)
        if (push) memory[wr_bin[3:0]] <= wr_data;

    always_ff @(posedge rd_clk or negedge rd_ready)
        if (!rd_ready) rd_data <= 0;
        else if (pop) rd_data <= memory[rd_bin[3:0]];

    always_ff @(posedge wr_clk or negedge wr_ready) begin
        if (!wr_ready) begin
            rd_meta <= 0;
            rd_sync <= 0;
            wr_bin <= 0;
            wr_gray <= 0;
            full <= 0;
        end else begin
            rd_meta <= rd_gray;
            rd_sync <= rd_meta;
            wr_bin <= wr_next;
            wr_gray <= wr_gray_next;
            // One lap ahead in binary flips the upper two Gray bits.
            full <= (wr_gray_next == {~rd_sync[4:3], rd_sync[2:0]});
        end
    end

    always_ff @(posedge rd_clk or negedge rd_ready) begin
        if (!rd_ready) begin
            wr_meta <= 0;
            wr_sync <= 0;
            rd_bin <= 0;
            rd_gray <= 0;
            empty <= 1;
        end else begin
            wr_meta <= wr_gray;
            wr_sync <= wr_meta;
            rd_bin <= rd_next;
            rd_gray <= rd_gray_next;
            empty <= (rd_gray_next == wr_sync);
        end
    end
endmodule
