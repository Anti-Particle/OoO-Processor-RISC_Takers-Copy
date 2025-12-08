// module icache_pipe_adv
// import cache_types::*;
// (
//   input  logic      clk,
//   input  logic      rst,

//   // cpu side signals, ufp -> upward facing port
//   input  logic [31:0]  ufp_addr,
//   input  logic         ufp_read,
//   output logic [255:0] ufp_line,
//   output logic         ufp_resp,

//   output logic [31:0]  ufp_raddr,
//   output logic         ufp_ready,

//   input  logic [31:0]  pc_monitor,         // unused here
//   input  logic         branch_mispredict,

//   // memory side signals, dfp -> downward facing port
//   output logic [31:0]  dfp_addr,
//   output logic         dfp_read,
//   input  logic [255:0] dfp_rdata,
//   input  logic         dfp_resp,
//   input  logic         dfp_ready,
//   input  logic         dfp_ack,

//   output logic         dfp_requesting,

//   output logic         error
// );

//   // -----------------------------------------
//   // Parameters / basic decode
//   // -----------------------------------------
//   localparam NUM_WAYS      = 2;
//   localparam INDEX_WIDTH   = 4;               // 16 sets
//   localparam OFFSET_WIDTH  = 5;               // 32B line
//   localparam TAG_WIDTH     = 32 - INDEX_WIDTH - OFFSET_WIDTH; // 23 s
//   localparam NUM_SETS      = 1 << INDEX_WIDTH;
//   localparam LINE_S    = 32;
//   localparam STREAM_DEPTH  = 4;               // 4-line stream buffer

//   typedef enum logic [1:0] {
//     CPU_IDLE,
//     CPU_LOOKUP,
//     CPU_WAIT_RES,
//     CPU_MISS_WAIT_FILL
//   } cpu_state_e;

//   typedef enum logic [1:0] {
//     DFP_IDLE,
//     DFP_REQ,
//     DFP_WAIT_RESP
//   } dfp_state_e;

//   typedef struct packed {
//     logic        valid;
//     logic [31:5] line_addr_hi;  // line address (base >> 5)
//     logic [255:0] data;
//   } sb_entry_t;

//   // -----------------------------------------
//   // Address breakdown helpers
//   // -----------------------------------------
//   function automatic [TAG_WIDTH-1:0] get_tag(input logic [31:0] addr);
//     get_tag = addr[31:9];
//   endfunction

//   function automatic [INDEX_WIDTH-1:0] get_index(input logic [31:0] addr);
//     get_index = addr[8:5];
//   endfunction

//   function automatic [31:0] line_base(input logic [31:0] addr);
//     line_base = {addr[31:5], 5'b0};
//   endfunction

//   // -----------------------------------------
//   // CPU side state
//   // -----------------------------------------
//   cpu_state_e          cpu_state_q, cpu_state_d;

//   logic                ufp_req_pending_q, ufp_req_pending_d;
//   logic [31:0]         ufp_addr_q, ufp_addr_d;

//   // Latched info for lookup / miss
//   logic [TAG_WIDTH-1:0]   req_tag_q,  req_tag_d;
//   logic [INDEX_WIDTH-1:0] req_idx_q,  req_idx_d;

//   logic [31:0]            miss_line_addr_q, miss_line_addr_d;
//   logic [INDEX_WIDTH-1:0] miss_index_q,     miss_index_d;
//   logic                   miss_victim_way_q, miss_victim_way_d;
//   logic [TAG_WIDTH-1:0]   miss_tag_q,      miss_tag_d;
//   logic                   demand_miss_pending_q, demand_miss_pending_d;

//   // Hit/miss / stream-buffer hit signals (from lookup stage)
//   logic                  cache_hit;
//   logic [NUM_WAYS-1:0]   way_hit;
//   logic                  hit_way_sel;            // 0 or 1
//   logic [255:0]          hit_line_data;

//   logic                  sb_hit;
//   logic [255:0]          sb_hit_line_data;

//   // Response pulse
//   logic                  ufp_resp_d,  ufp_resp_q;
//   logic [255:0]          ufp_line_d,  ufp_line_q;
//   logic [31:0]           ufp_raddr_d, ufp_raddr_q;

//   // -----------------------------------------
//   // DFP (memory) side state
//   // -----------------------------------------
//   dfp_state_e           dfp_state_q, dfp_state_d;
//   logic [31:0]          dfp_addr_q, dfp_addr_d;
//   logic                 dfp_read_q, dfp_read_d;
//   logic                 dfp_is_demand_q, dfp_is_demand_d; // 1 = demand miss, 0 = prefetch

//   // One-cycle flag used to drive cache fill
//   logic                 demand_fill_this_cycle;
//   logic                 prefetch_fill_this_cycle;

//   // -----------------------------------------
//   // PLRU array (1  per set, in sp_ff_array)
//   // -----------------------------------------
//   logic                 lru_cs;
//   logic                 lru_we;
//   logic [INDEX_WIDTH-1:0] correct_addr_index;
//   logic                 lru_wdata;
//   logic                 lru_rdata;

//   // -----------------------------------------
//   // Cache SRAM / FF array signals
//   // -----------------------------------------
//   logic [NUM_WAYS-1:0]              chip_select;
//   logic [NUM_WAYS-1:0]              we_data;
//   logic [NUM_WAYS-1:0]              we_tag;
//   logic [NUM_WAYS-1:0]              we_valid;

//   logic [NUM_WAYS-1:0][255:0]       wdata_arrays;
//   logic [NUM_WAYS-1:0][255:0]       rdata_arrays;

//   logic [NUM_WAYS-1:0][TAG_WIDTH-1:0] wtag_arrays;
//   logic [NUM_WAYS-1:0][TAG_WIDTH-1:0] rtag_arrays;

//   logic [NUM_WAYS-1:0]              wvalid_arrays;
//   logic [NUM_WAYS-1:0]              rvalid_arrays;

//   // We don't know exact width of wmask, assume 32 -mask for 256- line
//   logic [NUM_WAYS-1:0][31:0]        wmask_arrays;

//   // Second port signals (not used here; keep them benign)
//   logic [NUM_WAYS-1:0]              chip_select_tail;
//   logic [31:0]                      tail_addr;
//   logic [NUM_WAYS-1:0][TAG_WIDTH-1:0] tail_tag_arrays;
//   logic [NUM_WAYS-1:0]              tail_valid_arrays;

//   assign chip_select_tail = '1;
//   assign tail_addr        = 32'h0;

//   // -----------------------------------------
//   // Stream buffer
//   // -----------------------------------------
//   sb_entry_t                        sb_q[STREAM_DEPTH], sb_d[STREAM_DEPTH];
//   logic [$clog2(STREAM_DEPTH):0]    sb_count_q, sb_count_d;
//   logic [$clog2(STREAM_DEPTH)-1:0]  sb_head_q, sb_head_d;
//   logic [$clog2(STREAM_DEPTH)-1:0]  sb_tail_q, sb_tail_d;

//   logic                             stream_active_q, stream_active_d;
//   logic [31:0]                      stream_next_addr_q, stream_next_addr_d;

//   logic                             sb_full;
//   logic                             sb_empty;

//   localparam logic [$clog2(STREAM_DEPTH):0] STREAM_DEPTH_L = STREAM_DEPTH;

//   assign sb_full  = (sb_count_q == STREAM_DEPTH_L);
//   assign sb_empty = (sb_count_q == '0);

//   // -----------------------------------------
//   // SRAM instantiations (given)
//   // -----------------------------------------
//   generate
//     for (genvar i = 0; i < NUM_WAYS; i++) begin : arrays
//       fsm_cache_data_array data_array (
//         .clk0       (clk),
//         .csb0       (chip_select[i]),
//         .web0       (we_data[i]),
//         .wmask0     (wmask_arrays[i]),
//         .addr0      (correct_addr_index),
//         .din0       (wdata_arrays[i]),
//         .dout0      (rdata_arrays[i])
//       );

//       icache_tag_array tag_array (
//         .clk0       (clk),
//         .csb0       (chip_select[i]),
//         .web0       (we_tag[i]),
//         .addr0      (correct_addr_index),
//         .din0       (wtag_arrays[i]),
//         .dout0      (rtag_arrays[i]),

//         .clk1       (clk),
//         .csb1       (chip_select_tail[i]),
//         .addr1      (tail_addr[8:5]),
//         .dout1      (tail_tag_arrays[i])
//       );

//       dp_ff_array #(
//         .S_INDEX    (INDEX_WIDTH),
//         .WIDTH      (1)
//       ) valid_array (
//         .clk0       (clk),
//         .rst0       (rst),
//         .csb0       (chip_select[i]),
//         .web0       (we_valid[i]),
//         .addr0      (correct_addr_index),
//         .din0       (wvalid_arrays[i]),
//         .dout0      (rvalid_arrays[i]),

//         .csb1       (chip_select_tail[i]),
//         .web1       (1'b1),
//         .addr1      (tail_addr[8:5]),
//         .din1       ('0),
//         .dout1      (tail_valid_arrays[i])
//       );
//     end
//   endgenerate

//   sp_ff_array #(
//     .WIDTH      (1)
//   ) lru_array (
//     .clk0       (clk),
//     .rst0       (rst),
//     .csb0       (lru_cs),
//     .web0       (lru_we),
//     .addr0      (correct_addr_index),
//     .din0       (lru_wdata),
//     .dout0      (lru_rdata)
//   );

//   // -----------------------------------------
//   // Hit / miss resolve (uses rdata/rtag/rvalid from previous cycle)
//   // -----------------------------------------
//   always_comb begin
//     way_hit[0] = rvalid_arrays[0] && (rtag_arrays[0] == req_tag_q);
//     way_hit[1] = rvalid_arrays[1] && (rtag_arrays[1] == req_tag_q);

//     cache_hit     = way_hit[0] || way_hit[1];
//     hit_way_sel   = way_hit[1]; // if way1 hits, use 1; else 0
//     hit_line_data = hit_way_sel ? rdata_arrays[1] : rdata_arrays[0];
//   end

//   // -----------------------------------------
//   // Stream buffer hit (FIFO: only head can hit)
//   // -----------------------------------------
//   always_comb begin
//     if (!sb_empty &&
//         sb_q[sb_head_q].valid &&
//         (sb_q[sb_head_q].line_addr_hi == line_base(ufp_addr_q)[31:5])) begin
//       sb_hit           = 1'b1;
//       sb_hit_line_data = sb_q[sb_head_q].data;
//     end else begin
//       sb_hit           = 1'b0;
//       sb_hit_line_data = '0;
//     end
//   end

//   // -----------------------------------------
//   // CPU + Stream buffer next-state
//   // -----------------------------------------
//   always_comb begin
//     // Defaults for CPU state / request tracking
//     cpu_state_d           = cpu_state_q;
//     ufp_req_pending_d     = ufp_req_pending_q;
//     ufp_addr_d            = ufp_addr_q;
//     req_tag_d             = req_tag_q;
//     req_idx_d             = req_idx_q;

//     miss_line_addr_d      = miss_line_addr_q;
//     miss_index_d          = miss_index_q;
//     miss_victim_way_d     = miss_victim_way_q;
//     miss_tag_d            = miss_tag_q;
//     demand_miss_pending_d = demand_miss_pending_q;

//     // Defaults for CPU response
//     ufp_resp_d            = 1'b0;     // pulse
//     ufp_line_d            = ufp_line_q;
//     ufp_raddr_d           = ufp_raddr_q;

//     // Stream buffer defaults
//     sb_d               = sb_q;
//     sb_count_d         = sb_count_q;
//     sb_tail_d          = sb_tail_q;
//     sb_head_d          = sb_head_q;
//     stream_next_addr_d = stream_next_addr_q;
//     stream_active_d    = stream_active_q;

//     // ----------------------------
//     // CPU FSM
//     // ----------------------------
//     unique case (cpu_state_q)
//       CPU_IDLE: begin
//         // Accept new request if nothing pending and no demand miss in progress
//         if (ufp_read &&
//             !ufp_req_pending_q &&
//             !demand_miss_pending_q) begin
//           ufp_req_pending_d = 1'b1;
//           ufp_addr_d        = ufp_addr;
//           req_tag_d         = get_tag(ufp_addr);
//           req_idx_d         = get_index(ufp_addr);
//           cpu_state_d       = CPU_LOOKUP;
//         end
//       end

//       CPU_LOOKUP: begin
//         // This cycle drives correct_addr_index = req_idx_q and reads SRAM.
//         // Next cycle, rtag_arrays/rvalid_arrays/PLRU  are valid.
//         cpu_state_d = CPU_WAIT_RES;
//       end

//       CPU_WAIT_RES: begin
//         if (cache_hit) begin
//           // Hit in main cache
//           ufp_line_d        = hit_line_data;
//           ufp_raddr_d       = ufp_addr_q;
//           ufp_resp_d        = 1'b1;
//           ufp_req_pending_d = 1'b0;
//           cpu_state_d       = CPU_IDLE;
//         end
//         else if (sb_hit) begin
//           // Stream buffer hit at head: pop FIFO entry
//           ufp_line_d        = sb_hit_line_data;
//           ufp_raddr_d       = ufp_addr_q;
//           ufp_resp_d        = 1'b1;
//           ufp_req_pending_d = 1'b0;
//           cpu_state_d       = CPU_IDLE;

//           sb_d[sb_head_q].valid = 1'b0;
//           sb_head_d             = sb_head_q + 1'b1;
//           sb_count_d            = sb_count_q - 1'b1;
//         end
//         else begin
//           // True miss -> set up demand miss
//           miss_line_addr_d  = line_base(ufp_addr_q);
//           miss_index_d      = req_idx_q;
//           miss_tag_d        = req_tag_q;

//           // Victim select: prefer invalid way, else PLRU
//           if (!rvalid_arrays[0])       miss_victim_way_d = 1'b0;
//           else if (!rvalid_arrays[1])  miss_victim_way_d = 1'b1;
//           else                         miss_victim_way_d = lru_rdata; // 0->way0,1->way1

//           demand_miss_pending_d = 1'b1;
//           cpu_state_d           = CPU_MISS_WAIT_FILL;

//           // Start stream for N+1
//           stream_active_d       = 1'b1;
//           stream_next_addr_d    = line_base(ufp_addr_q) + LINE_S;
//         end
//       end

//       CPU_MISS_WAIT_FILL: begin
//         // Wait for DFP demand fill (flag from DFP FSM)
//         if (demand_fill_this_cycle) begin
//           ufp_line_d            = dfp_rdata;
//           ufp_raddr_d           = ufp_addr_q;
//           ufp_resp_d            = 1'b1;
//           ufp_req_pending_d     = 1'b0;
//           demand_miss_pending_d = 1'b0;
//           cpu_state_d           = CPU_IDLE;
//         end
//       end

//       default: cpu_state_d = CPU_IDLE;
//     endcase

//     // ----------------------------
//     // Prefetch fill integer unsignedo stream buffer (FIFO)
//     // ----------------------------
//     if (prefetch_fill_this_cycle) begin
//       if (!sb_full) begin
//         sb_d[sb_tail_q].valid        = 1'b1;
//         sb_d[sb_tail_q].line_addr_hi = dfp_addr_q[31:5];
//         sb_d[sb_tail_q].data         = dfp_rdata;

//         sb_tail_d  = sb_tail_q + 1'b1;
//         sb_count_d = sb_count_q + 1'b1;
//       end

//       // Next expected stream line: N+2, N+3, ...
//       stream_next_addr_d = dfp_addr_q + LINE_S;
//     end

//     // ----------------------------
//     // Branch mispredict flush
//     // ----------------------------
//     if (branch_mispredict) begin
//       cpu_state_d           = CPU_IDLE;
//       ufp_req_pending_d     = 1'b0;
//       demand_miss_pending_d = 1'b0;

//       // Kill stream buffer and stream state
//       stream_active_d       = 1'b0;
//       stream_next_addr_d    = '0;
//       sb_count_d            = '0;
//       sb_head_d             = '0;
//       sb_tail_d             = '0;
//       for (integer unsigned k = 0; k < STREAM_DEPTH; k++) begin
//         sb_d[k].valid        = 1'b0;
//         sb_d[k].line_addr_hi = '0;
//         sb_d[k].data         = '0;
//       end
//     end
//   end

//   // -----------------------------------------
//   // DFP FSM / prefetch control
//   // -----------------------------------------
//   always_comb begin
//     dfp_state_d       = dfp_state_q;
//     dfp_addr_d        = dfp_addr_q;
//     dfp_read_d        = dfp_read_q;
//     dfp_is_demand_d   = dfp_is_demand_q;

//     demand_fill_this_cycle   = 1'b0;
//     prefetch_fill_this_cycle = 1'b0;

//     // Start new DFP transaction if idle
//     if (dfp_state_q == DFP_IDLE) begin
//       if (demand_miss_pending_q && dfp_ready) begin
//         dfp_addr_d      = miss_line_addr_q;
//         dfp_is_demand_d = 1'b1;
//         dfp_read_d      = 1'b1;
//         dfp_state_d     = DFP_REQ;
//       end
//       else if (stream_active_q && !sb_full && dfp_ready) begin
//         // Stream prefetch N+1, N+2, ...
//         dfp_addr_d      = stream_next_addr_q;
//         dfp_is_demand_d = 1'b0;
//         dfp_read_d      = 1'b1;
//         dfp_state_d     = DFP_REQ;
//       end
//     end
//     else if (dfp_state_q == DFP_REQ) begin
//       // Hold dfp_addr, dfp_read until ack
//       if (dfp_ack) begin
//         dfp_read_d  = 1'b0;
//         dfp_state_d = DFP_WAIT_RESP;
//       end
//     end
//     else if (dfp_state_q == DFP_WAIT_RESP) begin
//       // Wait for dfp_resp; dfp_addr must stay stable
//       if (dfp_resp) begin
//         if (dfp_is_demand_q) begin
//           demand_fill_this_cycle = 1'b1;
//         end
//         else begin
//           prefetch_fill_this_cycle = 1'b1;
//         end
//         dfp_state_d = DFP_IDLE;
//       end
//     end

//     // On branch mispredict, we *don't* cancel the ongoing DFP txn,
//     // we just stop treating it as demand; fill will go to SB only.
//     if (branch_mispredict) begin
//       if (dfp_state_q == DFP_WAIT_RESP) begin
//         dfp_is_demand_d = 1'b0;
//       end
//     end
//   end

//   // -----------------------------------------
//   // SRAM / LRU control (chip_select, we, addr)
//   // -----------------------------------------
//   always_comb begin
//     // Defaults: idle / read-only, no write
//     correct_addr_index = req_idx_q; // default use current request index

//     for (integer unsigned i = 0; i < NUM_WAYS; i++) begin
//       chip_select[i]   = 1'b1;
//       we_data[i]       = 1'b1;
//       we_tag[i]        = 1'b1;
//       we_valid[i]      = 1'b1;
//       wdata_arrays[i]  = '0;
//       wtag_arrays[i]   = '0;
//       wvalid_arrays[i] = 1'b0;
//       wmask_arrays[i]  = '0;
//     end

//     lru_cs    = 1'b1;
//     lru_we    = 1'b1;
//     lru_wdata = 1'b0;

//     // Lookup read
//     if (cpu_state_q == CPU_LOOKUP) begin
//       correct_addr_index = req_idx_q;
//       for (integer unsigned i = 0; i < NUM_WAYS; i++) begin
//         chip_select[i] = 1'b0;    // read both ways
//         we_data[i]     = 1'b1;
//         we_tag[i]      = 1'b1;
//         we_valid[i]    = 1'b1;
//       end
//       lru_cs = 1'b0;   // read PLRU  for this set
//       lru_we = 1'b1;
//     end

//     // Demand fill: write victim line with dfp_rdata on dfp_resp
//     if (demand_fill_this_cycle) begin
//       correct_addr_index = miss_index_q;

//       for (integer unsigned i = 0; i < NUM_WAYS; i++) begin
//         if (i[0] == miss_victim_way_q) begin
//           chip_select[i]   = 1'b0;
//           we_data[i]       = 1'b0;
//           we_tag[i]        = 1'b0;
//           we_valid[i]      = 1'b0;
//           wdata_arrays[i]  = dfp_rdata;
//           wtag_arrays[i]   = miss_tag_q;
//           wvalid_arrays[i] = 1'b1;
//           wmask_arrays[i]  = '1;
//         end
//       end

//       // Update PLRU: new line is MRU, other way is LRU
//       lru_cs    = 1'b0;
//       lru_we    = 1'b0;
//       lru_wdata = ~miss_victim_way_q;
//     end

//     // (Optional) You can also update PLRU on cache hit:
//     // if (cache_hit && cpu_state_q == CPU_WAIT_RES) begin
//     //   correct_addr_index = req_idx_q;
//     //   lru_cs    = 1'b0;
//     //   lru_we    = 1'b0;
//     //   lru_wdata = ~hit_way_sel;
//     // end
//   end

//   // -----------------------------------------
//   // ufp_ready, dfp_requesting, error
//   // -----------------------------------------
//   assign ufp_ready       = (cpu_state_q == CPU_IDLE) &&
//                            !ufp_req_pending_q &&
//                            !demand_miss_pending_q;

//   assign dfp_addr        = dfp_addr_q;
//   assign dfp_read        = dfp_read_q;
//   assign dfp_requesting  = (dfp_state_q != DFP_IDLE);
//   assign error           = 1'b0; // tie-off for now

//   // -----------------------------------------
//   // Sequential
//   // -----------------------------------------
//   always_ff @(posedge clk or posedge rst) begin
//     if (rst) begin
//       cpu_state_q           <= CPU_IDLE;
//       ufp_req_pending_q     <= 1'b0;
//       ufp_addr_q            <= '0;
//       req_tag_q             <= '0;
//       req_idx_q             <= '0;
//       miss_line_addr_q      <= '0;
//       miss_index_q          <= '0;
//       miss_victim_way_q     <= 1'b0;
//       miss_tag_q            <= '0;
//       demand_miss_pending_q <= 1'b0;

//       dfp_state_q           <= DFP_IDLE;
//       dfp_addr_q            <= '0;
//       dfp_read_q            <= 1'b0;
//       dfp_is_demand_q       <= 1'b0;

//       ufp_resp_q            <= 1'b0;
//       ufp_line_q            <= '0;
//       ufp_raddr_q           <= '0;

//       sb_count_q            <= '0;
//       sb_head_q             <= '0;
//       sb_tail_q             <= '0;
//       stream_active_q       <= 1'b0;
//       stream_next_addr_q    <= '0;
//       for (integer unsigned i = 0; i < STREAM_DEPTH; i++) begin
//         sb_q[i].valid        <= 1'b0;
//         sb_q[i].line_addr_hi <= '0;
//         sb_q[i].data         <= '0;
//       end
//     end else begin
//       cpu_state_q           <= cpu_state_d;
//       ufp_req_pending_q     <= ufp_req_pending_d;
//       ufp_addr_q            <= ufp_addr_d;
//       req_tag_q             <= req_tag_d;
//       req_idx_q             <= req_idx_d;
//       miss_line_addr_q      <= miss_line_addr_d;
//       miss_index_q          <= miss_index_d;
//       miss_victim_way_q     <= miss_victim_way_d;
//       miss_tag_q            <= miss_tag_d;
//       demand_miss_pending_q <= demand_miss_pending_d;

//       dfp_state_q           <= dfp_state_d;
//       dfp_addr_q            <= dfp_addr_d;
//       dfp_read_q            <= dfp_read_d;
//       dfp_is_demand_q       <= dfp_is_demand_d;

//       ufp_resp_q            <= ufp_resp_d;
//       ufp_line_q            <= ufp_line_d;
//       ufp_raddr_q           <= ufp_raddr_d;

//       sb_count_q            <= sb_count_d;
//       sb_head_q             <= sb_head_d;
//       sb_tail_q             <= sb_tail_d;
//       stream_active_q       <= stream_active_d;
//       stream_next_addr_q    <= stream_next_addr_d;
//       for (integer unsigned i = 0; i < STREAM_DEPTH; i++) begin
//         sb_q[i]             <= sb_d[i];
//       end
//     end
//   end

//   // Drive outputs from registered values
//   always_comb begin
//     ufp_resp  = ufp_resp_q;
//     ufp_line  = ufp_line_q;
//     ufp_raddr = ufp_raddr_q;
//   end

// endmodule
