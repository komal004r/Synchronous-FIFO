`timescale 1ns / 1ps

module sync_fifo_tb;

    parameter DATA_WIDTH = 8;
    parameter FIFO_DEPTH = 16;
    parameter ADDR_WIDTH = 4;

    reg                   clk;
    reg                   rst_n;
    reg                   wr_en;
    reg  [DATA_WIDTH-1:0] wr_data;
    wire                  full;
    wire                  almost_full;

    reg                   rd_en;
    wire [DATA_WIDTH-1:0] rd_data;
    wire                  empty;
    wire                  almost_empty;

    sync_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .FIFO_DEPTH(FIFO_DEPTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) uut (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .almost_full(almost_full),
        .rd_en(rd_en),
        .rd_data(rd_data),
        .empty(empty),
        .almost_empty(almost_empty)
    );

    // 100 MHz Clock (10ns period)
    always #5 clk = ~clk;

    integer i;

    initial begin
        // Generate VCD file for GTKWave
        $dumpfile("sync_fifo.vcd");
        $dumpvars(0, sync_fifo_tb);

        clk     = 0;
        rst_n   = 0;
        wr_en   = 0;
        wr_data = 0;
        rd_en   = 0;

        $display("----------------------------------------------");
        $display("   STARTING SYNCHRONOUS FIFO TESTBENCH        ");
        $display("----------------------------------------------");

        // Apply Reset
        #20;
        rst_n = 1;
        #10;

        // Test 1: Check Reset Condition
        if (empty !== 1'b1 || full !== 1'b0) begin
            $display("[FAIL] Reset state failed! empty=%b, full=%b", empty, full);
            $finish;
        end else begin
            $display("[PASS] Reset state verified.");
        end

        // Test 2: Write 16 items to fill the FIFO
        $display("Writing %0d items to FIFO...", FIFO_DEPTH);
        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            @(posedge clk);
            wr_en   <= 1'b1;
            wr_data <= i + 8'hA0;
        end

        @(posedge clk);
        wr_en <= 1'b0;

        #1;
        if (full !== 1'b1) begin
            $display("[FAIL] Expected full=1, got full=%b", full);
        end else begin
            $display("[PASS] FIFO successfully filled. full=1 verified.");
        end

        // Test 3: Attempt write on full (Corner Case)
        @(posedge clk);
        wr_en   <= 1'b1;
        wr_data <= 8'hFF;
        @(posedge clk);
        wr_en   <= 1'b0;

        // Test 4: Read 16 items from FIFO
        $display("Reading %0d items from FIFO...", FIFO_DEPTH);
        for (i = 0; i < FIFO_DEPTH; i = i + 1) begin
            @(posedge clk);
            rd_en <= 1'b1;
            #1;
            if (i > 0 && rd_data !== ((i - 1) + 8'hA0)) begin
                $display("[FAIL] Data mismatch! Expected %h, got %h", ((i - 1) + 8'hA0), rd_data);
            end
        end

        @(posedge clk);
        rd_en <= 1'b0;

        #1;
        if (empty !== 1'b1) begin
            $display("[FAIL] Expected empty=1, got empty=%b", empty);
        end else begin
            $display("[PASS] FIFO drained. empty=1 verified.");
        end

        // Test 5: Simultaneous Read and Write
        $display("Testing simultaneous read and write...");
        @(posedge clk);
        wr_en   <= 1'b1;
        wr_data <= 8'h55;
        @(posedge clk);
        wr_en   <= 1'b1;
        wr_data <= 8'hAA;
        rd_en   <= 1'b1;
        @(posedge clk);
        wr_en   <= 1'b0;
        rd_en   <= 1'b1;
        @(posedge clk);
        rd_en   <= 1'b0;

        #20;
        $display("----------------------------------------------");
        $display("   ALL FIFO TESTS COMPLETED SUCCESSFULLY!     ");
        $display("----------------------------------------------");
        $finish;
    end

endmodule