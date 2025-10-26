module execute
import centralized_params::*;
import rv32i_types::*;
(
  output logic                         alu1_rsqueue_re,
  input  logic [ALU1_RES_Q_WIDTH-1:0]  alu1_rsqueue_rdata,
  input  logic                         alu1_rsqueue_empty,

  output logic                         mul1_rsqueue_re,
  input  logic [MUL1_RES_Q_WIDTH-1:0]  mul1_rsqueue_rdata,
  input  logic                         mul1_rsqueue_empty,

  output logic                         div1_rsqueue_re,
  input  logic [DIV1_RES_Q_WIDTH-1:0]  div1_rsqueue_rdata,
  input  logic                         div1_rsqueue_empty,

  output logic                         br1_rsqueue_re,
  input  logic [BR1_RES_Q_WIDTH-1:0]   br1_rsqueue_rdata,
  input  logic                         br1_rsqueue_empty
);

  //DW_mult_seq multiplier();
// To avoid warning
//

logic [ALU1_RES_Q_WIDTH-1:0] temp1;
logic temp2;
assign temp1 = alu1_rsqueue_rdata;
assign temp2 = alu1_rsqueue_empty;
//

logic [MUL1_RES_Q_WIDTH-1:0] temp3;
logic temp4;
assign temp3 = mul1_rsqueue_rdata;
assign temp4 = mul1_rsqueue_empty;

logic [DIV1_RES_Q_WIDTH-1:0] temp5;
logic temp6;
assign temp5 = div1_rsqueue_rdata;
assign temp6 = div1_rsqueue_empty;

logic [BR1_RES_Q_WIDTH-1:0] temp7;
logic temp8;
assign temp7 = br1_rsqueue_rdata;
assign temp8 = br1_rsqueue_empty;

assign alu1_rsqueue_re = '0;  // To avoid warning
assign mul1_rsqueue_re = '0;
assign div1_rsqueue_re = '0;
assign br1_rsqueue_re  = '0;


endmodule : execute