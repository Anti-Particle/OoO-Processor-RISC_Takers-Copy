module fsm_cache_tb;

    import testbench_types::*;

    input_transaction_t input_tr;
    output_transaction_t dut_out_tr, gold_out_tr;

    logic [31:0] addr_local;
    logic [31:0] data_local;
    bit          is_wr_local;
    logic [31:0]  set_idx;  // Really 4 bits, made 32 to avoid synth warning
    logic [31:0]  tag_val;  // Really 23 bits, made 32 to avoid synth warning
    logic [31:0]  word_off; // Really 3 bits, made 32 to avoid synth warning
    logic [22:0] tag_bits;
    logic [3:0]  set_bits;
    int tag_idx;


    initial begin
        $fsdbDumpfile("dump.fsdb");
        $fsdbDumpvars(0, "+all");
    end

    logic           clk;
    logic           rst;

    logic   [31:0]  ufp_addr;
    logic   [3:0]   ufp_rmask;
    logic   [3:0]   ufp_wmask;
    logic   [31:0]  ufp_rdata;
    logic   [31:0]  ufp_wdata;
    logic           ufp_resp;

    logic   [31:0]  dfp_addr;
    logic           dfp_read;
    logic           dfp_write;
    logic   [255:0] dfp_rdata;
    logic   [255:0] dfp_wdata;
    logic           dfp_resp;
    logic           dfp_ready;


    // mem_itf_wo_mask #(.CHANNELS(1), .DWIDTH(256)) dfp_interface(.clk(clk), .rst(rst));
    // simple_memory_256_wo_mask #(.DELAY(5)) dram (.itf(dfp_interface));

    mem_itf_banked mem_itf(.*);
    dram_w_burst_frfcfs_controller mem(.itf(mem_itf));

    fsm_cache dut (
      .clk        (clk),
      .rst        (rst),

      .ufp_addr   (ufp_addr),
      .ufp_rmask  (ufp_rmask),
      .ufp_wmask  (ufp_wmask),
      .ufp_rdata  (ufp_rdata),
      .ufp_wdata  (ufp_wdata),
      .ufp_resp   (ufp_resp),

      .dfp_addr   (dfp_addr),
      .dfp_read   (dfp_read),
      .dfp_write  (dfp_write),
      .dfp_rdata  (dfp_rdata),
      .dfp_wdata  (dfp_wdata),
      .dfp_resp   (dfp_resp),
      .dfp_ready  (dfp_ready)
    );

    dram_serdes transaction_translator (
      .clk         (clk),
      .rst         (rst),

      .dfp_addr    (dfp_addr),
      .dfp_read    (dfp_read),
      .dfp_write   (dfp_write),
      .dfp_rdata   (dfp_rdata),
      .dfp_wdata   (dfp_wdata),
      .dfp_resp    (dfp_resp),
      .dfp_ready   (dfp_ready),

      .bmem_addr   (mem_itf.addr),
      .bmem_read   (mem_itf.read),
      .bmem_write  (mem_itf.write),
      .bmem_wdata  (mem_itf.wdata),
      .bmem_ready  (mem_itf.ready),
      .bmem_raddr  (mem_itf.raddr),
      .bmem_rdata  (mem_itf.rdata),
      .bmem_rvalid (mem_itf.rvalid)
    );

    bit dram_error = mem_itf.error;

    initial begin
      clk = 1'b0;
    end

    always begin
      #1 clk = ~clk;
    end

    task drive_dut(input input_transaction_t inp, output output_transaction_t out);
        if(inp.rmask != '0 && inp.wmask != '0)
          $error("Both RMASK & WMASK are non-zero: rmask = %b, wmask = %b", inp.rmask, inp.wmask);

        if(inp.transaction_type == 1'b0 && inp.rmask == '0)
          $error("Transaction is read but rmask is 0: rmask = %h", inp.rmask);

				if(inp.transaction_type == 1'b1 && inp.wmask == '0)
          $error("Transaction is write but wmask is 0: wmask = %h", inp.wmask);

        if(inp.address[1:0] != 2'b00)
          $error("Address is not 4 byte aligned");

        out = '0;

        ufp_addr <= inp.address;

        if(inp.transaction_type == 1'b0) begin
          ufp_rmask <= inp.rmask;
          ufp_wmask <= '0;
          ufp_wdata <= '0;
        end
        else if (inp.transaction_type == 1'b1) begin
          ufp_wmask <= inp.wmask;
          ufp_rmask <= '0;
          ufp_wdata <= inp.wdata;
        end

        if(dfp_read) begin
          out.caused_allocate = 1'b1;
          out.dfp_raddr = dfp_addr;
        end
        if(dfp_write) begin
          out.caused_writeback = 1'b1;
          out.dfp_writeback_data = dfp_wdata;
          out.dfp_waddr          = dfp_addr;
        end
        if(inp.transaction_type == 1'b0 && dfp_resp) begin
          out.dfp_rdata = dfp_rdata;
        end

        do begin
          @(posedge clk);
        end while (ufp_resp != 1'b1);

        if(inp.transaction_type == 1'b0) begin
          out.returned_data = ufp_rdata;
          out.internal_data_array = dut.rdata_arrays[dut.hit_index];
        end
        else if(inp.transaction_type == 1'b1) begin
          out.wrote_data = ufp_wdata;
          out.internal_data_array = dut.wdata_arrays[dut.hit_index];
        end


        ufp_addr  <= 'x;
        ufp_rmask <= '0;
        ufp_wmask <= '0;
        ufp_wdata <= 'x;
    endtask : drive_dut

  task static do_tx(
    input  bit          is_write,
    input  logic [31:0] addr,
    input  logic [31:0] data = 32'h00000000
  );
    input_tr.address          = addr;
    input_tr.transaction_type = is_write;
    input_tr.rmask            = is_write ? 4'b0000 : 4'b1111;
    input_tr.wmask            = is_write ? 4'b1111 : 4'b0000;
    input_tr.wdata            = is_write ? data : 32'h00000000;

    drive_dut(input_tr, dut_out_tr);
    repeat (2) @(posedge clk);
  endtask

  //Main
  initial begin
    rst <= 1'b1;
    ufp_addr  <= 'x;
    ufp_rmask <= '0;
    ufp_wmask <= '0;
    ufp_wdata <= 'x;
    repeat (3) @(posedge clk);
    rst <= 1'b0;
    repeat (5) @(posedge clk);

    // ===============================================================
    // Clean write misses (allocate) → write hits (dirty)
    // ===============================================================
    for (int tag = 0; tag < 4; tag++) begin
      addr_local = {tag[22:0], 9'b000000000}; // tag<<9
      data_local = 32'hC0000000 + tag;
      do_tx(1'b1, addr_local, data_local);
    end

    // Write hits → dirty
    for (int tag = 0; tag < 4; tag++) begin
      addr_local = {tag[22:0], 9'b000000000};
      data_local = 32'hD0000000 + tag;
      do_tx(1'b1, addr_local, data_local);
    end

    // ===============================================================
    // Read hits + clean read misses (new set)
    // ===============================================================
    for (int tag = 0; tag < 4; tag++) begin
      addr_local = {tag[22:0], 9'b000000100}; // offset=4
      do_tx(1'b0, addr_local);
    end

    // new set (index=1)
    for (int tag = 0; tag < 4; tag++) begin
      addr_local = {tag[22:0], 5'b00001, 4'b0000};
      do_tx(1'b0, addr_local);
    end

    // ===============================================================
    // Dirty write misses (evict plru + writeback)
    // ===============================================================
    for (int tag = 4; tag < 8; tag++) begin
      addr_local = {tag[22:0], 9'b000000000};
      data_local = 32'hE0000000 + tag;
      do_tx(1'b1, addr_local, data_local);
    end

    // ===============================================================
    // Random plru stress
    // ===============================================================
    for (int iter = 0; iter < 64; iter++) begin
      is_wr_local = logic'($urandom_range(0,1));
      set_idx     = $urandom_range(0,15); // index [8:5]
      tag_val     = $urandom_range(0, (1<<23)-1); // tag [31:9]
      word_off    = $urandom_range(0,7);  // offset word
      addr_local  = {tag_val[22:0], set_idx[3:0], word_off[2:0], 2'b00};
      data_local  = 32'hABCD0000 + iter;
      do_tx(is_wr_local, addr_local, data_local);
    end

    // ===============================================================
    //  Read hits
    // ===============================================================
    for (int set_idx = 0; set_idx < 4; set_idx++) begin
      for (int way = 0; way < 4; way++) begin
        tag_idx = (set_idx + way) % 8;

        tag_bits  = tag_idx[22:0];
        set_bits  = set_idx[3:0];
        addr_local = {tag_bits, set_bits, 5'b00000};

        do_tx(1'b0, addr_local);
      end
    end

    $display("\n=== TEST COMPLETE ===");
    $finish;
  end

endmodule
