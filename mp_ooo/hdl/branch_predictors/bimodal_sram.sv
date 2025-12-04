module bimodal_sram
import predictor_types::*;
(
  input  logic          clk,
  input  logic          rst,


  input  logic          branch_resolved,
  input  logic          resolution_result,
  input  logic [31:0]   resolution_pc,

  input  logic [31:0]   current_pc,
  output logic          current_prediction
);

  logic [1:0] rdata_resolve_log;
  logic [1:0] rdata_request_log;

  logic chip_select;

  logic we_data;
  fsm_predictor_state rdata_request;
  fsm_predictor_state rdata_resolve;
  fsm_predictor_state wdata_resolve;

  assign rdata_resolve = fsm_predictor_state'(rdata_resolve_log);
  assign rdata_request = fsm_predictor_state'(rdata_request_log);

  logic we_valid;
  logic rvalid_request;
  logic rvalid_resolve;
  logic wvalid_resolve;

  logic [9:0] read_addr_index;
  logic [9:0] write_addr_index;

  assign read_addr_index  = current_pc[11:2];
  assign write_addr_index = resolution_pc[11:2];

  pht_counters_array current_state (
    .clk0       (clk),
    .csb0       (chip_select),
    .web0       (we_data),
    .addr0      (write_addr_index),
    .din0       (wdata_resolve),
    .dout0      (rdata_resolve_log),

    .clk1       (clk),
    .csb1       (chip_select),
    .addr1      (read_addr_index),
    .dout1      (rdata_request_log)
  );

  dp_ff_array #(
    .S_INDEX(10)
  ) valid_array (
    .clk0  (clk),
    .rst0  (rst),

    .csb0  (chip_select),
    .web0  (we_valid),
    .addr0 (write_addr_index),
    .din0  (wvalid_resolve),
    .dout0 (rvalid_resolve),

    .csb1  (chip_select),
    .web1  (1'b1),
    .addr1 (read_addr_index),
    .din1  (1'b1),    // Unsure
    .dout1 (rvalid_request)
  );

  always_comb begin
    current_prediction = 1'b1; //Weakly taken

    if(rvalid_request) begin
      if(rdata_request == weakly_taken || rdata_request == strongly_taken)
        current_prediction = 1'b1;
      else
        current_prediction = 1'b0;
    end
  end

  always_comb begin
    chip_select = 1'b0; //Enable

    we_data       = 1'b1; //Disable
    wdata_resolve = strongly_not_taken; // Default value

    we_valid       = 1'b1;
    wvalid_resolve = 1'b0;

    if(branch_resolved) begin

      we_valid       = 1'b0; //Enable
      wvalid_resolve = 1'b1;

      we_data     = 1'b0;

      if(rvalid_resolve) begin
        unique case(rdata_resolve)
          strongly_not_taken: begin
            if(resolution_result)
              wdata_resolve = weakly_not_taken;
            else
              wdata_resolve = strongly_not_taken;
          end
          weakly_not_taken: begin
            if(resolution_result)
              wdata_resolve = weakly_taken;
            else
              wdata_resolve = strongly_not_taken;
          end
          weakly_taken: begin
            if(resolution_result)
              wdata_resolve = strongly_taken;
            else
              wdata_resolve = weakly_not_taken;
          end
          strongly_taken: begin
            if(resolution_result)
              wdata_resolve = strongly_taken;
            else
              wdata_resolve = weakly_taken;
          end
          default: begin
            wdata_resolve = strongly_not_taken;
          end
        endcase
      end
      else begin
        if(resolution_result)
          wdata_resolve = weakly_taken;
        else
          wdata_resolve = weakly_not_taken;
      end
    end
  end

endmodule