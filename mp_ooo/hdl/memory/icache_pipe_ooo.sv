module icache_pipe_ooo
import cache_types::*;
import bram_types::*;
(
  input  logic      clk,
  input  logic      rst,

  // cpu side signals, ufp -> upward facing port
  input  logic   [31:0]  ufp_addr,
  input  logic           ufp_read,
  output logic   [255:0] ufp_line,
  output logic           ufp_resp,

  output logic   [31:0]  ufp_raddr,
  output logic           ufp_ready,

  input  logic           bqueue_full,

  input  logic           cache_mem_stall,

  input  logic   [31:0]  pc_monitor,

  input  logic           branch_mispredict,

  // memory side signals, dfp -> downward facing port
  output logic  [31:0]  dfp_addr,
  output logic          dfp_read,
  input  logic  [255:0] dfp_rdata,
  input  logic          dfp_resp,
  input  logic  [31:0]  dfp_raddr,
  //input   logic  [31:0]  dfp_raddr,
  input  logic          dfp_ready,
  input  logic          dfp_ack,

  output logic          dfp_requesting,

  output logic           error,

  input  logic           is_itrans_in_queue,
  input  bram_type_t     is_itrans_type
);

  logic cache_mem_stall_sink;
  assign cache_mem_stall_sink = cache_mem_stall;

  logic [31:0] pc_mon_sink;
  assign pc_mon_sink = pc_monitor;

  logic  idfp_ack_sink;
  assign idfp_ack_sink = dfp_ack;

  assign error = (ufp_read && !ufp_ready);

  logic        input_transaction_valid;
  logic [31:0] input_transaction_addr;

  logic [31:9] addr_tag;
  logic [8:5]  addr_index;
  logic [4:0]  addr_offset;
  assign addr_tag    = input_transaction_addr[31:9];
  assign addr_index  = input_transaction_addr[8:5];
  assign addr_offset = input_transaction_addr[4:0];

  logic [31:9] addr_tag_comb;
  logic [8:5]  addr_index_comb;
  logic [4:0]  addr_offset_comb;
  assign addr_tag_comb    = ufp_addr[31:9];
  assign addr_index_comb  = ufp_addr[8:5];
  assign addr_offset_comb = ufp_addr[4:0]; 

  logic chip_select [2]; //active low, use !mem_access

  logic we_data  [2];
  logic we_tag   [2];
  logic we_valid [2];

  logic [255:0] rdata_arrays  [2]; //wires
  logic [31:9]  rtag_arrays   [2]; //wires
  logic         rvalid_arrays [2]; //wires

  logic [255:0] wdata_arrays  [2];
  logic [31:9]  wtag_arrays   [2]; 
  logic         wvalid_arrays [2];

  logic [31:0]  wmask_arrays  [2];

  logic         lru_cs;
  logic         lru_we;
  logic         lru_rdata;
  logic         lru_wdata;

  logic         coldest_way;

  logic         is_hit;
  logic         hit_index;
  
  // logic         is_hit_next_line;

  logic [1:0]   hit_array;

  logic [8:5]   correct_addr_index;

  inst_mshr_entry_t transaction_head;
  inst_mshr_entry_t transaction_tail;


  logic chip_select_tail [2];
  assign chip_select_tail[0] = 1'b0;
  assign chip_select_tail[1] = 1'b0;

  logic [31:0] tail_addr;
  assign tail_addr = transaction_tail.addr;
  logic [31:9] tail_tag_arrays [2];

  logic tail_hit;
  logic tail_valid_arrays [2];

  logic just_wrote_transaction;

  logic just_sent_dfp_transaction;

  logic was_read;

  logic signed [31:0] stbuf_addr_diff;
  assign stbuf_addr_diff = $signed(transaction_tail.addr - pc_monitor);

  logic outstanding_miss_detect;
  assign outstanding_miss_detect = was_read && !is_hit;

  always_ff @(posedge clk) begin
    if(rst)
      was_read <= 1'b0;
    else if(ufp_read)
      was_read <= 1'b1;
    else
      was_read <= 1'b0;
  end

    //   transaction_tail.valid <= 1'b1;
    //   transaction_tail.addr  <= input_transaction_addr;
    //   transaction_tail.transaction_type  <= trans_outstanding;

  always_ff @(posedge clk) begin
    if(rst) begin
      transaction_head <= '0;
      transaction_tail <= '0;
    end
    else if(branch_mispredict) begin
      transaction_head.valid <= 1'b0;
      transaction_head.transaction_type <= trans_none;
      
      transaction_tail.valid <= 1'b0;
      transaction_tail.transaction_type <= trans_none;
    end
    else if(outstanding_miss_detect) begin
      transaction_tail.valid            <= 1'b1;
      transaction_tail.addr             <= input_transaction_addr;
      transaction_tail.transaction_type <= trans_outstanding;

      transaction_head.valid            <= 1'b1;
      transaction_head.addr             <= input_transaction_addr + 32'd32;
      transaction_head.transaction_type <= trans_next_line;
    end
    else if(stbuf_addr_diff >= 128) begin
      transaction_tail.valid            <= 1'b0;
    end
    else if(transaction_tail.valid && dfp_ready && !tail_hit) begin
      transaction_tail.valid            <= 1'b1;
      transaction_tail.addr             <= transaction_head.addr;
      transaction_tail.transaction_type <= transaction_head.transaction_type;

      transaction_head.valid            <= 1'b1;
      transaction_head.addr             <= transaction_head.addr + 32'd32;
      transaction_head.transaction_type <= trans_stream_buffer;
    end
    else if(stbuf_addr_diff < 128 && !(stbuf_addr_diff < 0))
      transaction_tail.valid            <= 1'b1;
    // else if(cache_mem_stall) begin
    //   transaction_tail.valid <= 1'b1;
    //   transaction_tail.addr  <= input_transaction_addr;
    //   transaction_tail.transaction_type  <= trans_outstanding;

  end

  always_comb begin
    correct_addr_index = '0;

    // if(just_wrote_transaction) begin
    //   correct_addr_index = ufp_addr[8:5];
    // end
    if(dfp_resp)
      correct_addr_index = dfp_raddr[8:5];
    else if(input_transaction_valid) begin
      correct_addr_index = addr_index;
    end
    else if(ufp_read) begin
      correct_addr_index = ufp_addr[8:5];
    end
  end

  

  always_ff @(posedge clk) begin
    if(rst)
      just_wrote_transaction <= 1'b0;
    else if(dfp_resp)
      just_wrote_transaction <= 1'b1;
    else if(just_wrote_transaction)
      just_wrote_transaction <= 1'b0;
  end

  // assign correct_addr_index = addr_index;

  generate for (genvar i = 0; i < 2; i++) begin : arrays
    fsm_cache_data_array data_array (
        .clk0       (clk),
        .csb0       (chip_select[i]),
        .web0       (we_data[i]),
        .wmask0     (wmask_arrays[i]),
        .addr0      (correct_addr_index),
        .din0       (wdata_arrays[i]),
        .dout0      (rdata_arrays[i])
    );
    icache_tag_array tag_array (
        .clk0       (clk),
        .csb0       (chip_select[i]),
        .web0       (we_tag[i]),
        .addr0      (correct_addr_index),
        .din0       (wtag_arrays[i]),
        .dout0      (rtag_arrays[i]),

        .clk1       (clk),
        .csb1       (chip_select_tail[i]),
        .addr1      (tail_addr[8:5]),
        .dout1      (tail_tag_arrays[i])
    );
    dp_ff_array valid_array (
        .clk0       (clk),
        .rst0       (rst),
        .csb0       (chip_select[i]),
        .web0       (we_valid[i]),
        .addr0      (correct_addr_index),
        .din0       (wvalid_arrays[i]),
        .dout0      (rvalid_arrays[i]),

        .csb1       (chip_select_tail[i]),
        .web1       (1'b1),
        .addr1      (tail_addr[8:5]),
        .din1       ('0),
        .dout1      (tail_valid_arrays[i])
    );
  end endgenerate

  sp_ff_array #(          // X1:X2:X3, X1 = X2 or X3, X2 = 1 or 2, X3 = 3 or 4
      .WIDTH      (1)
  ) lru_array (
      .clk0       (clk),
      .rst0       (rst),
      .csb0       (lru_cs),
      .web0       (lru_we),
      .addr0      (correct_addr_index),
      .din0       (lru_wdata),
      .dout0      (lru_rdata)
  );

  always_comb begin
    for(integer unsigned i = 0; i < 2; i++) begin
      chip_select[i] = 1'b0;
    end

    lru_cs = 1'b0;
  end

  always_comb begin : UFP_PORT_HIT
    is_hit    = 1'b0;
    hit_index = '0;

    for(integer unsigned i = 0; i < 2; i++) begin
      if(rvalid_arrays[i] && (rtag_arrays[i] == addr_tag)) begin
        is_hit = 1'b1;
        hit_index = 1'(i);
        break;
      end
    end
  end

  always_comb begin
    coldest_way = ~lru_rdata;
  end

  always_comb begin : TAIL_HIT
    tail_hit = 1'b0;

    for(integer unsigned i = 0; i < 2; i++) begin
      if(tail_valid_arrays[i] && (tail_tag_arrays[i] == tail_addr[31:9])) begin
        tail_hit = 1'b1;
        break;
      end
    end
  end

  always_ff @(posedge clk) begin
    if(rst) begin
      input_transaction_valid <= 1'b0;
      input_transaction_addr  <= '0;
    end
    else if(ufp_read && ufp_ready) begin
      input_transaction_valid <= 1'b1;
      input_transaction_addr  <= ufp_addr;
    end
    else if(ufp_resp || branch_mispredict) begin
      input_transaction_valid <= 1'b0;
    end
  end

  always_comb begin
    ufp_resp  = 1'b0;
    ufp_line  = '0;
    ufp_raddr = '0;

    if(input_transaction_valid) begin
      if(is_hit && !just_wrote_transaction) begin
        ufp_resp  = 1'b1;
        ufp_line  = rdata_arrays[hit_index];
        ufp_raddr = input_transaction_addr;
      end
    end
    // else if(dfp_resp) begin
    //   ufp_resp  = 1'b1;
    //   ufp_line  = dfp_rdata;
    //   ufp_raddr = dfp_addr;
    // end
  end

  always_comb begin
    ufp_ready = 1'b1;

    // if(just_wrote_transaction)
    //   ufp_ready = 1'b0;
    if(input_transaction_valid && just_wrote_transaction)
      ufp_ready = 1'b0;
    else if(input_transaction_valid && !is_hit)
      ufp_ready = 1'b0;
    else if(transaction_tail.transaction_type == trans_outstanding)
      ufp_ready = 1'b0;
  end
  
  always_ff @(posedge clk) begin
    if(rst)
      just_sent_dfp_transaction <= 1'b0;
    else if(transaction_tail.valid && dfp_ready && !just_sent_dfp_transaction && !tail_hit)
      just_sent_dfp_transaction <= 1'b1;
    else if(just_sent_dfp_transaction)
      just_sent_dfp_transaction <= 1'b0;
  end

  // always_comb begin
  //   dfp_requesting = 1'b0;
  //   dfp_addr = '0;
  //   dfp_read = '0;

  //   if(transaction_tail.valid && !dfp_ready && !just_sent_dfp_transaction)
  //     dfp_requesting = 1'b1;
  //   else if(transaction_tail.valid && dfp_ready && !just_sent_dfp_transaction) begin
  //     dfp_addr[31:5] = transaction_tail.addr[31:5];
  //     dfp_addr[4:0] = '0;
  //     dfp_read = 1'b1;
  //   end
  // end

  always_ff @(posedge clk) begin
    if(rst) begin
      dfp_requesting <= 1'b0;
      dfp_addr <= '0;
      dfp_read <= '0;
    end
    else if(transaction_tail.valid && !dfp_ready && !tail_hit) begin
      dfp_requesting <= 1'b1;
      dfp_addr <= '0;
      dfp_read <= '0;
    end
    else if(transaction_tail.valid && dfp_ready && !tail_hit && !bqueue_full && !(is_itrans_in_queue && is_itrans_type == type_inst)) begin
      dfp_addr[31:5] <= transaction_tail.addr[31:5];
      dfp_addr[4:0] <= '0;
      dfp_read <= 1'b1;
    end
    else begin
      dfp_requesting <= 1'b0;
      dfp_addr <= '0;
      dfp_read <= '0;
    end
  end

  always_comb begin

    for(integer i = 0; i < 2; i++) begin
        we_data  [i] = 1'b1;
        we_tag   [i] = 1'b1;
        we_valid [i] = 1'b1;

        wdata_arrays[i]  = rdata_arrays[i];
        wtag_arrays[i]   = '0;
        wmask_arrays[i]  = '0;
        wvalid_arrays[i] = '0;
    end

    lru_we = 1'b1; // Disable
    lru_wdata = 1'b0;

    if(ufp_read) begin
      if(is_hit) begin
        lru_we = 1'b0; //Enable
        lru_wdata = hit_index;
      end
    end
    if(dfp_resp) begin
      wmask_arrays[coldest_way] = '1;
      wdata_arrays[coldest_way] = dfp_rdata;
      we_data[coldest_way] = 1'b0;

      wvalid_arrays[coldest_way] = 1'b1;
      we_valid[coldest_way] = 1'b0;

      wtag_arrays[coldest_way] = dfp_raddr[31:9]; //tag
      we_tag[coldest_way] = 1'b0;

      lru_we = 1'b0; //Enable
      lru_wdata = coldest_way;
    end
  end



endmodule : icache_pipe_ooo
