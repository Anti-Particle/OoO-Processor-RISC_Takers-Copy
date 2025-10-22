module issue
import centralized_params::*;
import rv32i_types::*;
(
  input  rn_is_t   rn_is_in,

  output logic                         alu1_rsqueue_we,
  output logic [ALU1_RES_Q_WIDTH-1:0]  alu1_rsqueue_wdata,
  input  logic                         alu1_rsqueue_full,

  output logic     issue_stall
  
);

  assign issue_stall = alu1_rsqueue_full;

endmodule : issue