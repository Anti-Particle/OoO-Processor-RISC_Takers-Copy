module issue
import centralized_params::*;
import rv32i_types::*;
(
  input logic     clk,
  input logic     rst,
  input rn_is_t   rn_is_in

  
);

  buffer_queue #(
    .DEPTH(ALU1_RES_Q_DEPTH),
    .WIDTH(ALU1_RES_Q_WIDTH))
  alu1_reservation_queue(
    .clk      (clk),
    .rst      (rst)

    
  );


endmodule : issue