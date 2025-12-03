module icache_pipe
import cache_types::*;
(
  input  logic      clk,
  input  logic      rst,

  // cpu side signals, ufp -> upward facing port
  input  logic   [31:0]  ufp_addr,
  input  logic           ufp_read,
  output logic   [63:0]  ufp_rdata,
  output logic   [255:0] ufp_line,
  output logic           ufp_resp,

  output logic   [31:0]  ufp_raddr,
  output logic           ufp_ready,

  input  logic   [31:0]  pc_monitor,

  input  logic           branch_mispredict,

  // memory side signals, dfp -> downward facing port
  output  logic  [31:0]  dfp_addr,
  output  logic          dfp_read,
  input   logic  [255:0] dfp_rdata,
  input   logic          dfp_resp,
  //input   logic  [31:0]  dfp_raddr,
  input   logic          dfp_ready,
  input   logic          dfp_ack,

  output  logic          dfp_requesting,

  output logic           error
);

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

  logic chip_select [4]; //active low, use !mem_access

  logic we_data  [4];
  logic we_tag   [4];
  logic we_valid [4];

  logic [255:0] rdata_arrays  [4]; //wires
  logic [31:9]  rtag_arrays   [4]; //wires
  logic         rvalid_arrays [4]; //wires

  logic [255:0] wdata_arrays  [4];
  logic [31:9]  wtag_arrays   [4]; 
  logic         wvalid_arrays [4];

  logic [31:0]  wmask_arrays  [4];

  logic         lru_cs;
  logic         lru_we;
  logic [2:0]   lru_rdata;
  logic [2:0]   lru_wdata;

  logic [1:0]   coldest_way;

  logic         is_hit;
  logic [1:0]   hit_index;
  
  // logic         is_hit_next_line;

  logic [3:0]   hit_array;

  logic [8:5]   correct_addr_index;

  logic outstanding_is_already_served;
  

  inst_dfp_state dfp_state, dfp_state_next;
  inst_mshr_entry_t current_dfp_transaction;
  inst_mshr_entry_t dfp_transaction_in_progress;
  inst_dfp_transaction_type dfp_trans_prog_type;
  inst_dfp_transaction_type current_dfp_trans_type;


  logic [4:0] stream_buffer_history[4];
  logic [4:0] stream_buffer_differenes[3];

  assign stream_buffer_differenes[0] = stream_buffer_history[1] - stream_buffer_history[0];
  assign stream_buffer_differenes[1] = stream_buffer_history[2] - stream_buffer_history[1];
  assign stream_buffer_differenes[2] = stream_buffer_history[3] - stream_buffer_history[2];

  logic stream_buffer_confident;
  logic stream_buffer_confirmed;

  assign stream_buffer_confident = stream_buffer_differenes[0] == stream_buffer_differenes[1] && (stream_buffer_differenes[0] != 5'd0);

  // assign stream_buffer_confirmed = (stream_buffer_differenes[0] == stream_buffer_differenes[1]) && (stream_buffer_differenes[0] != 5'd0) &&
  //                                  (stream_buffer_differenes[1] == stream_buffer_differenes[2]) && !branch_mispredict;

  assign stream_buffer_confirmed = 1'b0;

  always_ff @(posedge clk) begin

    if(rst || branch_mispredict || pc_monitor[4:0] == 5'b00000) begin
      for(integer unsigned i = 0; i < 4; i++) begin
        stream_buffer_history[i] <= '0;
      end
    end

    else begin
      for(integer unsigned i = 0; i < 3; i++) begin
        stream_buffer_history[i] <= stream_buffer_history[i + 1];
      end

      stream_buffer_history[3] <= pc_monitor[4:0];
    end

  end

  

  logic just_wrote_transaction;

  always_comb begin
    correct_addr_index = '0;

    // if(just_wrote_transaction) begin
    //   correct_addr_index = ufp_addr[8:5];
    // end
    if(dfp_state == idfp_allocate && dfp_resp && dfp_trans_prog_type == trans_next_line)
      correct_addr_index = dfp_transaction_in_progress.addr[8:5];
    else if(dfp_state == idfp_allocate && dfp_trans_prog_type == trans_outstanding)
      correct_addr_index = dfp_transaction_in_progress.addr[8:5];
    // else if(input_transaction_valid) begin
    //   correct_addr_index = addr_index;
    // end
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

  generate for (genvar i = 0; i < 4; i++) begin : arrays
    fsm_cache_data_array data_array (
        .clk0       (clk),
        .csb0       (chip_select[i]),
        .web0       (we_data[i]),
        .wmask0     (wmask_arrays[i]),
        .addr0      (correct_addr_index),
        .din0       (wdata_arrays[i]),
        .dout0      (rdata_arrays[i])
    );
    fsm_cache_tag_array tag_array (
        .clk0       (clk),
        .csb0       (chip_select[i]),
        .web0       (we_tag[i]),
        .addr0      (correct_addr_index),
        .din0       (wtag_arrays[i]),
        .dout0      (rtag_arrays[i])
    );
    sp_ff_array valid_array (
        .clk0       (clk),
        .rst0       (rst),
        .csb0       (chip_select[i]),
        .web0       (we_valid[i]),
        .addr0      (correct_addr_index),
        .din0       (wvalid_arrays[i]),
        .dout0      (rvalid_arrays[i])
    );
  end endgenerate

  sp_ff_array #(          // X1:X2:X3, X1 = X2 or X3, X2 = 1 or 2, X3 = 3 or 4
      .WIDTH      (3)
  ) lru_array (
      .clk0       (clk),
      .rst0       (rst),
      .csb0       (lru_cs),
      .web0       (lru_we),
      .addr0      (correct_addr_index),
      .din0       (lru_wdata),
      .dout0      (lru_rdata)
  );

  inst_mshr_entry_t outstanding_miss;
  inst_mshr_entry_t next_line;
  inst_mshr_entry_t stream_buffer;

  //assign stream_buffer = '0;


  always_comb begin
    for(integer unsigned i = 0; i < 4; i++) begin
      chip_select[i] = 1'b0;
    end

    lru_cs = 1'b0;
  end

  always_comb begin
    is_hit    = 1'b0;
    hit_index = '0;

    for(integer unsigned i = 0; i < 4; i++) begin
      if(rvalid_arrays[i] && (rtag_arrays[i] == addr_tag)) begin
        is_hit = 1'b1;
        hit_index = 2'(i);
        break;
      end
    end
  end

  // always_comb begin
  //   is_hit_next_line = 1'b0;

  //   for(integer unsigned i = 0; i < 4; i++) begin
  //     if(rvalid_arrays[i] && (rtag_arrays[i] == next_line.addr[31:9])) begin
  //       is_hit_next_line = 1'b1;
  //       break;
  //     end
  //   end
  // end

  always_comb begin
    unique casez(lru_rdata)
      3'b?11:
        coldest_way = 2'd0;
      3'b?01:
        coldest_way = 2'd1;
      3'b1?0:
        coldest_way = 2'd2;
      3'b0?0:
        coldest_way = 2'd3;
      default:
        coldest_way = 2'd0; 
    endcase
  end

  /*
  ufp_rdata
  ufp_resp
  ufp_line
  ufp_addr_latch
  ufp_raddr
  */

  always_ff @(posedge clk) begin
    if(rst) begin
      input_transaction_valid <= 1'b0;
      input_transaction_addr  <= '0;
    end
    else if(ufp_read && ufp_ready) begin
      input_transaction_valid <= 1'b1;
      input_transaction_addr  <= ufp_addr;
    end
    else begin
      input_transaction_valid <= 1'b0;
    end
  end

  always_comb begin
    ufp_resp  = 1'b0;
    ufp_line  = '0;
    ufp_raddr = '0;
    ufp_rdata = '0;

    if(input_transaction_valid) begin
      if(is_hit && !just_wrote_transaction) begin
        ufp_resp  = 1'b1;
        ufp_line  = rdata_arrays[hit_index];
        
        if(addr_offset > 5'd24) begin
          ufp_rdata[63:32] = '0;
          ufp_rdata[31:0] = rdata_arrays[hit_index][(addr_offset * 8) +: 32];
        end
        else
          ufp_rdata = rdata_arrays[hit_index][(addr_offset * 8) +: 64];

        ufp_raddr = input_transaction_addr;
      end
    end
    else if(dfp_resp && ((dfp_trans_prog_type == trans_outstanding))) begin// || outstanding_is_already_served)) begin
      ufp_resp  = 1'b1;
      ufp_line  = dfp_rdata;

      if(addr_offset > 5'd24) begin
          ufp_rdata[63:32] = '0;
          ufp_rdata[31:0] = dfp_rdata[(addr_offset * 8) +: 32];
        end
      else
        ufp_rdata = dfp_rdata[(addr_offset * 8) +: 64];

      ufp_raddr = input_transaction_addr;
    end
    else if(dfp_resp && !just_wrote_transaction && outstanding_miss.valid && (input_transaction_addr == dfp_transaction_in_progress.addr)) begin
      ufp_resp  = 1'b1;
      ufp_line  = dfp_rdata;
      
      if(addr_offset > 5'd24) begin
          ufp_rdata[63:32] = '0;
          ufp_rdata[31:0] = dfp_rdata[(addr_offset * 8) +: 32];
        end
      else
        ufp_rdata = dfp_rdata[(addr_offset * 8) +: 64];

      ufp_raddr = input_transaction_addr;
    end
  end

  always_comb begin
    ufp_ready = 1'b1;

    // if(just_wrote_transaction)
    //   ufp_ready = 1'b0;
    if(input_transaction_valid && !is_hit)
      ufp_ready = 1'b0;
    else if(outstanding_miss.valid)
      ufp_ready = 1'b0;
    else if((dfp_state != idfp_idle) && (dfp_trans_prog_type == trans_outstanding))
      ufp_ready = 1'b0; 
  end

  always_ff @(posedge clk) begin : OUTSTANDING
    if(rst)
      outstanding_miss <= '0;
    else if(dfp_resp && dfp_trans_prog_type == trans_outstanding)
      outstanding_miss.valid <= 1'b0;
    else if(input_transaction_valid && !is_hit) begin

      // if(
      //   !(dfp_transaction_in_progress.valid && (dfp_transaction_in_progress.addr == input_transaction_addr))
      //   ) 
      // begin
        outstanding_miss.valid <= 1'b1;
        outstanding_miss.addr  <= input_transaction_addr;
      //end
    end
    else if(dfp_resp && !just_wrote_transaction && outstanding_miss.valid && (input_transaction_addr == dfp_transaction_in_progress.addr))
      outstanding_miss.valid <= 1'b0;
  end

  // always_ff @(posedge clk) begin
  //   if(rst)
  //     outstanding_is_already_served <= 1'b0;
  //   else if(input_transaction_valid && !is_hit) begin
  //     if(dfp_transaction_in_progress.valid && (dfp_transaction_in_progress.addr == input_transaction_addr)) begin
  //       outstanding_is_already_served <= 1'b1;
  //     end
  //   end
  //   else if(dfp_resp && outstanding_is_already_served)
  //     outstanding_is_already_served <= 1'b0;
  // end

  always_ff @(posedge clk) begin : NEXT_LINE
    if(rst) begin
      next_line   <= '0;
    end
    // else if((current_dfp_trans_type == trans_next_line) && is_hit_next_line)
    //   next_line.valid <= 1'b0;
    else if(branch_mispredict)
      next_line.valid <= 1'b0;
    else if(dfp_resp && (dfp_transaction_in_progress.addr == next_line.addr))
      next_line.valid <= 1'b0;
    else if(input_transaction_valid && !is_hit) begin
      next_line.valid        <= 1'b1;
      next_line.addr         <= input_transaction_addr + 32'd32;
    end
    else if(dfp_resp && dfp_trans_prog_type == trans_next_line)
      next_line.valid        <= 1'b0;


    //next_line.valid <= 1'b0;
  end

  always_ff @(posedge clk) begin
    if(rst) begin
      stream_buffer <= '0;
    end
    else if(branch_mispredict)
      stream_buffer.valid <= 1'b0;
    else if(input_transaction_valid && !is_hit)
      stream_buffer.valid <= 1'b0;
    else if(dfp_resp && (dfp_transaction_in_progress.addr == stream_buffer.addr))
      stream_buffer.valid <= 1'b0;
    else if(stream_buffer_confirmed) begin
      stream_buffer.valid <= 1'b1;

      if(dfp_transaction_in_progress.valid && dfp_trans_prog_type == trans_next_line)
        stream_buffer.addr <= dfp_transaction_in_progress.addr + 32'd32;
      else
        stream_buffer.addr <= input_transaction_addr + 32'd32;
    end
    else if(dfp_resp && dfp_trans_prog_type == trans_stream_buffer)
      stream_buffer.valid <= 1'b0;
  end

  always_comb begin
    current_dfp_transaction = '0;
    current_dfp_trans_type  = trans_none;

    if(outstanding_miss.valid) begin
      current_dfp_transaction = outstanding_miss;
      current_dfp_trans_type  = trans_outstanding;
    end
    else if(next_line.valid) begin
      current_dfp_transaction = next_line;
      current_dfp_trans_type  = trans_next_line;
    end
    else if(stream_buffer.valid) begin
      current_dfp_transaction = stream_buffer;
      current_dfp_trans_type  = trans_stream_buffer;
    end
  end

  always_ff @(posedge clk) begin
    if(rst) begin
      dfp_transaction_in_progress <= '0;
      dfp_trans_prog_type         <= trans_none;
    end
    else if(dfp_resp) begin
      dfp_transaction_in_progress <= '0;
      dfp_trans_prog_type         <= trans_none;
    end
    else if((dfp_state == idfp_idle) && current_dfp_transaction.valid) begin
      dfp_transaction_in_progress <= current_dfp_transaction;

      if(outstanding_miss.valid)
        dfp_trans_prog_type <= trans_outstanding;
      else if(next_line.valid)
        dfp_trans_prog_type <= trans_next_line;
      else if(stream_buffer.valid)
        dfp_trans_prog_type <= trans_stream_buffer;
    end
  end

  always_ff @(posedge clk) begin
    if(rst)
      dfp_state <= idfp_idle;
    else
      dfp_state <= dfp_state_next;
  end

  always_comb begin
    dfp_state_next = dfp_state;

    dfp_requesting = 1'b0;
    dfp_addr       = '0;
    dfp_read       = 1'b0;

    unique case(dfp_state)
      idfp_idle: begin
        if(current_dfp_transaction.valid) begin
          // if((current_dfp_trans_type == trans_next_line) && is_hit_next_line)
          //   dfp_state_next = idfp_idle;
          // else
            dfp_state_next = idfp_prealloc;
        end
      end
      idfp_prealloc: begin
        dfp_requesting = 1'b1;

        if(!dfp_ready)
          dfp_state_next = idfp_prealloc;
        else begin
          dfp_addr[31:5] = dfp_transaction_in_progress.addr[31:5];
          dfp_addr[4:0] = '0;
          dfp_read = 1'b1;

          if(!dfp_ack)
            dfp_state_next = idfp_prealloc;
          else
            dfp_state_next = idfp_allocate;
        end
      end
      idfp_allocate: begin
        dfp_requesting = 1'b1;

        dfp_addr[31:5] = dfp_transaction_in_progress.addr[31:5];
        dfp_addr[4:0] = '0;

        if(!dfp_resp)
          dfp_state_next = idfp_allocate;
        else begin
          dfp_state_next = idfp_idle;
        end
      end
      default: begin
        dfp_requesting = 1'bx;
        dfp_addr       = 'x;
        dfp_read       = 1'bx;
      end
    endcase
  end

  always_comb begin

    for(integer i = 0; i < 4; i++) begin
        we_data  [i] = 1'b1;
        we_tag   [i] = 1'b1;
        we_valid [i] = 1'b1;

        wdata_arrays[i]  = rdata_arrays[i];
        wtag_arrays[i]   = '0;
        wmask_arrays[i]  = '0;
        wvalid_arrays[i] = '0;
    end

    lru_we = 1'b1; // Disable
    lru_wdata[0] = 1'b0;
    lru_wdata[1] = 1'b0;
    lru_wdata[2] = 1'b0;

    if(ufp_read) begin
      if(is_hit) begin
        lru_we = 1'b0; //Enable
        lru_wdata[0] = hit_index > 2'd1  ? 1'b1 : 1'b0;
        lru_wdata[1] = hit_index <= 2'd1 ? (hit_index == 2'd1 ? 1'b1 : 1'b0) : lru_rdata[1];
        lru_wdata[2] = hit_index > 2'd1  ? (hit_index == 2'd3 ? 1'b1 : 1'b0) : lru_rdata[2]; 
      end
    end
    else if(dfp_state == idfp_allocate) begin
      if(dfp_resp) begin
        wmask_arrays[coldest_way] = '1;
        wdata_arrays[coldest_way] = dfp_rdata;
        we_data[coldest_way] = 1'b0;

        wvalid_arrays[coldest_way] = 1'b1;
        we_valid[coldest_way] = 1'b0;

        wtag_arrays[coldest_way] = dfp_transaction_in_progress.addr[31:9]; //tag
        we_tag[coldest_way] = 1'b0;

        lru_we = 1'b0; //Enable
        lru_wdata[0] = coldest_way > 2'd1  ? 1'b1 : 1'b0;
        lru_wdata[1] = coldest_way <= 2'd1 ? (coldest_way == 2'd1 ? 1'b1 : 1'b0) : lru_rdata[1];
        lru_wdata[2] = coldest_way > 2'd1  ? (coldest_way == 2'd3 ? 1'b1 : 1'b0) : lru_rdata[2];
      end
    end 
  end

endmodule : icache_pipe
