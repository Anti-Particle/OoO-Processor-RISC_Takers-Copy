module mul_div_tb();

  logic clk;
  initial clk <= 1'b0;
  always #1 clk <= ~clk;

  logic rst;

  initial begin
      $fsdbDumpfile("dump.fsdb");
      if ($test$plusargs("NO_DUMP_ALL_ECE411")) begin
          $fsdbDumpvars(0, dut, "+all");
          $fsdbDumpoff();
      end else begin
          $fsdbDumpvars(0, "+all");
      end
  end

  execute dut(
    .clk(clk),
    .rst(rst)
  );

  initial begin

    rst <= 1'b1;
    repeat (2) @(posedge clk);

    rst <= 1'b0;

    force dut.mul1_a = 32'd5;
    force dut.mul1_b = 32'd4;
    force dut.mul1_begin = 1'b1;

    repeat (1) @(posedge clk);

    force dut.mul1_begin = 1'b0;

    repeat(8) @(posedge clk);

    release dut.mul1_a;
    release dut.mul1_b;
    release dut.mul1_begin;

    force dut.div1_a = 32'd22;
    force dut.div1_b = 32'd5;
    force dut.div1_begin = 1'b1;

    repeat (1) @(posedge clk);

    force dut.div1_begin = 1'b0;

    repeat (8) @(posedge clk);

    release dut.div1_a;
    release dut.div1_b;
    release dut.div1_begin;

    repeat (10) @(posedge clk);


    $finish();
  end

endmodule