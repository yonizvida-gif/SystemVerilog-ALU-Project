// Checks that reset clears the register bank immediately,
// without waiting for the next clock edge (asynchronous reset).
module reset_test;
    bit clk;
    bit reset;
    int errors = 0;

    always #10 clk = ~clk;

    alu_mem_if intf (.clk(clk), .reset(reset));
    alu_mem    dut  (.intf(intf.dut_mp));

    task write_reg(input logic [1:0] a, input logic [7:0] d);
        @(negedge clk);
        intf.enable = 1; intf.rd_wr = 0; intf.addr = a; intf.wr_data = d;
        @(negedge clk);
        intf.enable = 0;
    endtask

    task check(input string name, input logic [7:0] actual);
        if (actual !== 8'h00) begin
            errors++;
            $display("FAIL: %s = %0h, expected 0", name, actual);
        end
        else $display("PASS: %s = 0", name);
    endtask

    initial begin
        intf.enable = 0; intf.rd_wr = 0; intf.addr = 0; intf.wr_data = 0;
        #1 reset = 1;
        repeat (2) @(negedge clk);
        reset = 0;

        write_reg(0, 8'h55);
        write_reg(1, 8'hA3);

        // Read register 0, so rd_data is also non-zero before reset
        @(negedge clk);
        intf.enable = 1; intf.rd_wr = 1; intf.addr = 0;
        @(negedge clk);
        intf.enable = 0;
        repeat (2) @(posedge clk);
        #1 if (intf.rd_data !== 8'h55) begin
            errors++;
            $display("FAIL: rd_data = %0h before reset, expected 55", intf.rd_data);
        end

        // Assert reset between two clock edges and check before the next edge
        #2 reset = 1;
        #2;
        check("A", dut.m1.mem_reg[0]);
        check("B", dut.m1.mem_reg[1]);
        check("rd_data", intf.rd_data);

        if (errors == 0) $display("TEST PASSED");
        else             $display("TEST FAILED, errors = %0d", errors);
        $finish;
    end
endmodule
