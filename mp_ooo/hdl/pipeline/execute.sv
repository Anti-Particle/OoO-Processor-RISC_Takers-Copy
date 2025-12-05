module execute
import centralized_params::*;
import rv32i_types::*;
(
  input  logic                                    clk,
  input  logic                                    rst,

  output logic                                    alu1_rsqueue_re0,
  output logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_rsqueue_read_index0,
  input  alu_transaction_t                        alu1_rsqueue_rdata0,
  input  logic                                    alu1_rsqueue_empty,
  output logic                                    alu1_rsqueue_re1,
  output logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_rsqueue_read_index1,
  input  alu_transaction_t                        alu1_rsqueue_rdata1,

  input  logic [1:0]                              alu1_rsqueue_ready_input  [ALU1_RES_Q_DEPTH],
  input  logic                                    alu1_rsqueue_valid_inputs [ALU1_RES_Q_DEPTH],
  input  logic                                    alu1_writeback_busy0,
  input  logic                                    alu1_writeback_busy1,
  output logic [PADDR_WIDTH-1:0]                  alu1_paddr1_0,
  output logic [PADDR_WIDTH-1:0]                  alu1_paddr2_0,
  input  logic [31:0]                             alu1_pdata1_0,
  input  logic [31:0]                             alu1_pdata2_0,

  output logic [PADDR_WIDTH-1:0]                  alu1_paddr1_1,
  output logic [PADDR_WIDTH-1:0]                  alu1_paddr2_1,
  input  logic [31:0]                             alu1_pdata1_1,
  input  logic [31:0]                             alu1_pdata2_1,

  output ex_wb_t                                  alu1_wb_out0,
  output ex_wb_t                                  alu1_wb_out1,

  output logic                                    mul1_rsqueue_re,
  output logic [$clog2(MUL1_RES_Q_DEPTH) - 1 : 0] mul1_rsqueue_read_index,
  input  mul_transaction_t                        mul1_rsqueue_rdata,
  input  logic                                    mul1_rsqueue_empty,

  input  logic [1:0]                              mul1_rsqueue_ready_input  [MUL1_RES_Q_DEPTH],
  input  logic                                    mul1_rsqueue_valid_inputs [MUL1_RES_Q_DEPTH],
  input  logic                                    mul1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                  mul1_paddr1,
  output logic [PADDR_WIDTH-1:0]                  mul1_paddr2,
  input  logic [31:0]                             mul1_pdata1,
  input  logic [31:0]                             mul1_pdata2,

  output logic                                    div1_rsqueue_re,
  output logic [$clog2(DIV1_RES_Q_DEPTH) - 1 : 0] div1_rsqueue_read_index,
  input  div_transaction_t                        div1_rsqueue_rdata,
  input  logic                                    div1_rsqueue_empty,
  input logic div1_rsqueue_actually_empty,

  input  logic [1:0]                              div1_rsqueue_ready_input  [DIV1_RES_Q_DEPTH],
  input  logic                                    div1_rsqueue_valid_inputs [DIV1_RES_Q_DEPTH],
  input  logic                                    div1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                  div1_paddr1,
  output logic [PADDR_WIDTH-1:0]                  div1_paddr2,
  input  logic [31:0]                             div1_pdata1,
  input  logic [31:0]                             div1_pdata2,

  output logic                                    br1_rsqueue_re,
  output logic [$clog2(BR1_RES_Q_DEPTH) - 1 : 0]  br1_rsqueue_read_index,
  input  br_cmp_transaction_t                     br1_rsqueue_rdata,
  input  logic                                    br1_rsqueue_empty,

  input  logic [1:0]                              br1_rsqueue_ready_input  [BR1_RES_Q_DEPTH],
  input  logic                                    br1_rsqueue_valid_inputs [BR1_RES_Q_DEPTH],
  input  logic                                    br1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                  br1_paddr1,
  output logic [PADDR_WIDTH-1:0]                  br1_paddr2,
  input  logic [31:0]                             br1_pdata1,
  input  logic [31:0]                             br1_pdata2,

  output logic                                    mem1_rsqueue_re,
  //output logic [$clog2(MEM1_RES_Q_DEPTH) - 1 : 0] mem1_rsqueue_read_index,
  input  mem_transaction_t                        mem1_rsqueue_rdata,
  input  logic                                    mem1_rsqueue_empty,

  input  logic                                    mem1_writeback_busy,
  output logic [PADDR_WIDTH-1:0]                  mem1_paddr1,
  output logic [PADDR_WIDTH-1:0]                  mem1_paddr2,
  input  logic [31:0]                             mem1_pdata1,
  input  logic [31:0]                             mem1_pdata2,  

  input  logic                                    committing_dmem_write,
  output logic                                    sent_store_to_wb,
  output logic                                    store_in_progress,
  output logic                                    store_in_progress_flopped,
  input  logic                                    dcache_is_holding,
  input  logic                                    dcache_started_holding,

  output ex_wb_t                                  mul1_wb_out,
  output ex_wb_t                                  div1_wb_out,
  output ex_wb_t                                  br1_wb_out,
  output ex_wb_t                                  mem1_wb_out,

  output logic [31:0]                             dmem_addr,
  output logic [3:0]                              dmem_rmask,
  output logic [3:0]                              dmem_wmask,
  input  logic [31:0]                             dmem_rdata,
  output logic [31:0]                             dmem_wdata,
  input  logic                                    dmem_resp,
  input  logic [31:0]                             dmem_raddr,

  input  logic                                    branch_mispredict
  
);

  alu_fu    alu1_functional_unit(.*);
  mul_fu    mul1_functional_unit(.*);
  div_fu    div1_functional_unit(.*);
  br_cmp_fu br1_functional_unit (.*);
  mem_fu    mem1_functional_unit(.*);
  
endmodule : execute
