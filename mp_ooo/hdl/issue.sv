module issue
import centralized_params::*;
import rv32i_types::*;
(
  input  rn_is_t   rn_is_in,

  output logic                         alu1_rsqueue_we,
  output logic [ALU1_RES_Q_WIDTH-1:0]  alu1_rsqueue_wdata,
  input  logic                         alu1_rsqueue_full,

  output logic                         mul1_rsqueue_we,
  output logic [MUL1_RES_Q_WIDTH-1:0]  mul1_rsqueue_wdata,
  input  logic                         mul1_rsqueue_full,

  output logic                         div1_rsqueue_we,
  output logic [DIV1_RES_Q_WIDTH-1:0]  div1_rsqueue_wdata,
  input  logic                         div1_rsqueue_full,

  output logic     issue_stall
  
);

  assign issue_stall = alu1_rsqueue_full | mul1_rsqueue_full | div1_rsqueue_full;

  assign alu1_rsqueue_we = '0;  // To avoid warning
  assign alu1_rsqueue_wdata = '0; // To avoid warning

  assign mul1_rsqueue_we = '0;  // To avoid warning
  assign mul1_rsqueue_wdata = '0; // To avoid warning

  assign div1_rsqueue_we = '0;  // To avoid warning
  assign div1_rsqueue_wdata = '0; // To avoid warning


  
  rn_is_t temp; // To avoid warning
  assign temp = rn_is_in;  // To avoid warning

  
  always_comb begin
    if((rn_is_in.opcode == op_reg) || (rn_is_in.opcode == op_imm)) begin
    end
  end

endmodule : issue