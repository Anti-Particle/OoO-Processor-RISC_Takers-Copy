// module pipelined_cache_1cyc
// #(
//   parameter  2_N_WAYS = 2,
// )
// (
//   input  logic      clk,
//   input  logic      rst,

//   // cpu side signals, ufp -> upward facing port
//   input  logic   [31:0]  ufp_addr,
//   input  logic   [3:0]   ufp_rmask,
//   input  logic   [3:0]   ufp_wmask,
//   output logic   [31:0]  ufp_rdata,
//   input  logic   [31:0]  ufp_wdata,
//   output logic           ufp_resp,
//   output logic   [255:0] ufp_line,
  
//   output logic   [31:0]  ufp_addr_latch,
  
//   output logic           ufp_rresp,
//   output logic   [31:0]  ufp_raddr,
//   output logic           ufp_wresp,
//   output logic   [31:0]  ufp_waddr,

//   input  logic           speculative_write,
//   input  logic           speculative_resolved,
//   input  logic           speculative_invalidate,

//   input  logic           prefetch_next_line
// );

//   localparam NUM_WAYS = 2 << 2_N_WAYS;

//   logic  is_memory_access;
//   assign is_memory_access = ufp_rmask != '0 || ufp_wmask != '0;

//   logic  is_read_request;
//   assign is_read_request = ufp_rmask != '0;

//   logic  is_write_request;
//   assign is_write_request = ufp_wmask != '0;

//   logic [3:0]   ufp_rmask_latch;
//   logic [3:0]   ufp_wmask_latch;
//   logic [31:0]  ufp_wdata_latch;

//   generate for (genvar i = 0; i < NUM_WAYS; i++) begin : arrays
//     fsm_cache_data_array data_array (
//         .clk0       (clk),
//         .csb0       (chip_select[i]),
//         .web0       (we_data[i]),
//         .wmask0     (wmask_arrays[i]),
//         .addr0      (correct_addr_index),
//         .din0       (wdata_arrays[i]),
//         .dout0      (rdata_arrays[i])
//     );
//     fsm_cache_tag_array tag_array (
//         .clk0       (clk),
//         .csb0       (chip_select[i]),
//         .web0       (we_tag[i]),
//         .addr0      (correct_addr_index),
//         .din0       (wtag_arrays[i]),
//         .dout0      (rtag_arrays[i])
//     );
//     sp_ff_array valid_array (
//         .clk0       (clk),
//         .rst0       (rst),
//         .csb0       (chip_select[i]),
//         .web0       (we_valid[i]),
//         .addr0      (correct_addr_index),
//         .din0       (wvalid_arrays[i]),
//         .dout0      (rvalid_arrays[i])
//     );
//     sp_ff_array dirty_array (
//         .clk0       (clk),
//         .rst0       (rst),
//         .csb0       (chip_select[i]),
//         .web0       (we_dirty[i]),
//         .addr0      (correct_addr_index),
//         .din0       (wdirty_arrays[i]),
//         .dout0      (rdirty_arrays[i])
//     );
//   end endgenerate

//   sp_ff_array #(          // X1:X2:X3, X1 = X2 or X3, X2 = 1 or 2, X3 = 3 or 4
//       .WIDTH      (NUM_WAYS - 1)
//   ) lru_array (
//       .clk0       (clk),
//       .rst0       (rst),
//       .csb0       (lru_cs),
//       .web0       (lru_we),
//       .addr0      (correct_addr_index),
//       .din0       (lru_wdata),
//       .dout0      (lru_rdata)
//   );

//   always_ff @(posedge clk) begin
//     if(is_read_request) begin
      
//     end
//   end

// endmodule : pipelined_cache_1cyc
