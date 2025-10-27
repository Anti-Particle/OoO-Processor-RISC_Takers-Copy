module indexing_queue_tb;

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

  localparam WIDTH = 32;
  localparam ADDR_WIDTH = $clog2(16);

  logic             we;    //in
  logic [WIDTH-1:0] wdata; //in
  logic             re;    //in
  logic [WIDTH-1:0] rdata; //out
  logic             full;  //out
  logic             empty; //out
  logic [ADDR_WIDTH:0] wptr_index;

  logic [ADDR_WIDTH:0] index;
  logic index_enable;
  logic [WIDTH - 1:0] index_data;

  typedef enum logic [1:0] { 
    idle  = 2'b00,
    read  = 2'b01,
    write = 2'b10,
    re_wr = 2'b11 
  } cycle_label;

  cycle_label state;

  indexing_buffer_queue #(.DEPTH(16), .WIDTH(WIDTH)) dut (.*);

  logic [ADDR_WIDTH:0] hold_wptr_index;

  initial begin

    rst <= 1'b1;
    repeat (2) @(posedge clk);
    rst <= 1'b0;

    we <= 1'b0;   //Zero
    wdata <= 'x;
    re <= 1'b0;
    state <= idle;
    repeat (1) @(posedge clk);

    re <= 1'b1;  // Read empty queue after reset
    state <= read;
    repeat (1) @(posedge clk);

    re <= 1'b0;
    state <= idle;
    repeat (1) @(posedge clk);

    we <= 1'b1;   // Write into empty queue and read from empty queue at the same time
    wdata <= 32'hbeefeceb;
    re <= 1'b1;
    state <= re_wr;
    repeat (1) @(posedge clk);

    we <= 1'b0;  //Read from queue with 1 entry
    wdata <= 'x;
    state <= read;
    repeat (1) @(posedge clk);

    // Read from empty queue again but not after reset
    repeat (1) @(posedge clk);

    re <= 1'b0;           //Write for 4 cycles, cycle 1
    we <= 1'b1;
    wdata <= 32'h11111111;
    state <= write;
    repeat (1) @(posedge clk);

    wdata <= 32'h22222222; //cycle 2
    repeat (1) @(posedge clk);

    wdata <= 32'h33333333; //cycle 3
    repeat (1) @(posedge clk);

    wdata <= 32'h44444444; //cycle 4
    repeat (1) @(posedge clk);

    we <= 1'b0;   // read 2 times, cycle 1
    wdata <= 'x;
    re <= 1'b1;
    state <= read;
    repeat (1) @(posedge clk);

    //cycle 2
    repeat (1) @(posedge clk);

    // Index into queue and change value (changing value that hasn't been pushed into queue, technically possible but don't want to do)
    index_enable <= 1'b1;
    index_data <= 32'hFFFFFFFF;
    index <= 5'b00100;

    re <= 1'b0;   //Do nothing for 5 cycles, still 2 items

    repeat (1) @(posedge clk);
    index_enable <= 1'b0;

    state <= idle;
    repeat (5) @(posedge clk);

    re <= 1'b1;   //Keep extracting for 2 cycles, cycle 1
    state <= read;
    repeat (1) @(posedge clk);

    //cycle 2
    repeat (1) @(posedge clk);

    //Try extracting from empty queue
    repeat (1) @(posedge clk);

    re <= 1'b0;   //Do nothing for 1 cycle
    state <= idle;
    repeat (1) @(posedge clk);

    for(int i = 0; i < 24; i++) begin //Try overfilling, 16 sdhould go, 8 more should not go
      re <= 1'b0;
      we <= 1'b1;
      wdata <= 32'd0 + i;
      state <= write;
      if(i == 3) begin
        hold_wptr_index = wptr_index;   // Storing index so we can come back to this later to edit
      end
      repeat (1) @(posedge clk);
    end

    we <= 1'b0;   //wait do nothing
    wdata <= 'x;
    re <= 1'b0;

    // Index into specific queue index and change value (twice)
    index_enable <= 1'b1;
    index_data <= 32'hF0000000;
    index <= 5'b01100;
    state <= idle;
    repeat (1) @(posedge clk);

    index_enable <= 1'b1;
    index_data <= 32'h000F0000;
    index <= 5'b01101;
    state <= idle;
    repeat (1) @(posedge clk);

    //index_enable = 1'b0;
    we <= 1'b1;   // Read & write at the same time when queue is full
    wdata <= 32'heceb1234;
    re <= 1'b1;
    state <= re_wr;
    repeat (1) @(posedge clk);

    // Edit stored index from before
    index_enable <= 1'b1;
    index_data <= 32'h00100000;
    index <= hold_wptr_index;
    repeat (1) @(posedge clk);
    index_enable <= 1'b0;

    we <= 1'b0;   //Try over-extracting, 16 should go fine, 8 should not
    wdata <= 'x;
    re <= 1'b1;
    state <= read;
    repeat (24) @(posedge clk);

    re <= 1'b0;   //idle for 5 cycles
    state <= idle;
    repeat (5) @(posedge clk);

    for(int i = 0; i < 5; i++) begin
      we <= 1'b1;   // add 5 elements
      wdata <= 32'hbcde0000 + i;
      state <= write;
      repeat (1) @(posedge clk);
    end

    for(int i = 5; i < 10; i++) begin
      we <= 1'b1;   // read and write for 5 cycles
      re <= 1'b1;
      wdata <= 32'heceb0000 + i;
      state <= re_wr;
      repeat (1) @(posedge clk);
    end

    we <= 1'b0;  //idle for 4 cycles, 5 elements left
    re <= 1'b0;
    wdata <= 'x;
    state <= idle;
    repeat (4) @(posedge clk);

    for(int i = 0; i < 5; i++) begin
      re <= 1'b1; // read remaining elements for 5 cycles
      state <= read;
      repeat (1) @(posedge clk);
    end

    re <= 1'b0;     // last 5 cycle idle, finish
    state <= idle;
    repeat (5) @(posedge clk);

    $finish();
  end


endmodule