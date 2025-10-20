module dram_tb;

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

  logic   [31:0]  dfp_addr;
  logic           dfp_read;
  logic           dfp_write;
  logic   [255:0] dfp_rdata;
  logic   [255:0] dfp_wdata;
  logic           dfp_resp;
  logic           dfp_ready;


  mem_itf_banked bmem_intf(.*);
  dram_w_burst_frfcfs_controller mem(.itf(bmem_intf));

  dram_serdes dut (
    .clk            (clk),
    .rst            (rst),

    .dfp_addr       (dfp_addr),
    .dfp_read       (dfp_read),
    .dfp_write      (dfp_write),
    .dfp_rdata      (dfp_rdata),
    .dfp_wdata      (dfp_wdata),
    .dfp_resp       (dfp_resp),
    .dfp_ready      (dfp_ready),

    .bmem_addr      (bmem_intf.addr),
    .bmem_read      (bmem_intf.read),
    .bmem_write     (bmem_intf.write),
    .bmem_wdata     (bmem_intf.wdata),
    .bmem_ready     (bmem_intf.ready),
    .bmem_raddr     (bmem_intf.raddr),
    .bmem_rdata     (bmem_intf.rdata),
    .bmem_rvalid    (bmem_intf.rvalid)
  );

  logic error_dram;
  assign error_dram = bmem_intf.error;

  initial begin

    rst <= 1'b1;
    repeat (2) @(posedge clk);
    rst <= 1'b0;

    dfp_write <= 1'b0;
    dfp_wdata <= '0;
    dfp_read  <= 1'b0;

    // for(int i = 0; i < 4; i++) begin

    //   do begin
    //     @(posedge clk);
    //   end while (dfp_ready != 1'b1);

    //   dfp_addr <= i * 32;
    //   dfp_read <= 1'b1;
    //   repeat (1) @(posedge clk);

    //   dfp_read <= 1'b0;

    //   do begin
    //     @(posedge clk);
    //   end while (dfp_resp != 1'b1);

    //   repeat (2) @(posedge clk);

    // end

    do begin
      @(posedge clk);
    end while (dfp_ready != 1'b1);

    //Write 0x0

    dfp_addr <= 0;
    dfp_write <= 1'b1;
    dfp_wdata <= 256'hbeef1234eceb5678cafe01234567890123456789eceb9876543210abcdef1234;
    repeat (1) @(posedge clk);

    dfp_wdata <= '0;
    dfp_write <= 1'b0;

    do begin
      @(posedge clk);
    end while (dfp_resp != 1'b1);

    //Write 0x32

    dfp_addr <= 32'd32;
    dfp_write <= 1'b1;
    dfp_wdata <= 256'h0011223344556677889900aabbccddeeff0011223344556677889900aabbccdd;
    repeat (1) @(posedge clk);

    dfp_wdata <= '0;
    dfp_write <= 1'b0;

    do begin
      @(posedge clk);
    end while (dfp_resp != 1'b1);

    //Read 0x0

    dfp_addr <= '0;
    dfp_write <= 1'b0;
    dfp_wdata <= '0;
    dfp_read <= 1'b1;
    repeat (1) @(posedge clk);

    dfp_read <= 1'b0;

    do begin
      @(posedge clk);
    end while (dfp_resp != 1'b1);

    //Read 0x32

    dfp_addr <= 32'd32;
    dfp_write <= 1'b0;
    dfp_wdata <= '0;
    dfp_read <= 1'b1;
    repeat (1) @(posedge clk);

    dfp_read <= 1'b0;

    do begin
      @(posedge clk);
    end while (dfp_resp != 1'b1);

    $finish();
  end


endmodule