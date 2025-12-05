module bimodal_predictor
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

  fsm_predictor_state current_state [1024];

  logic [9:0] read_index;
  assign read_index = current_pc[11:2];

  logic [9:0] write_index;
  assign write_index = resolution_pc[11:2];

  assign current_prediction = (current_state[read_index] == strongly_taken) || (current_state[read_index] == weakly_taken);

  always_ff @(posedge clk) begin
    if(rst) begin
      for(integer unsigned i = 0; i < 1024; i++) begin
        current_state[i] <= weakly_taken;
      end
    end
    else if(branch_resolved) begin
      unique case(current_state[write_index])
        strongly_not_taken: begin
          if(resolution_result)
            current_state[write_index] <= weakly_not_taken;
          else
            current_state[write_index] <= strongly_not_taken;
        end
        weakly_not_taken: begin
          if(resolution_result)
            current_state[write_index] <= weakly_taken;
          else
            current_state[write_index] <= strongly_not_taken;
        end
        weakly_taken: begin
          if(resolution_result)
            current_state[write_index] <= strongly_taken;
          else
            current_state[write_index] <= weakly_not_taken;
        end
        strongly_taken: begin
          if(resolution_result)
            current_state[write_index] <= strongly_taken;
          else
            current_state[write_index] <= weakly_taken;
        end
        default: begin
          current_state[write_index] <= strongly_not_taken;
        end
      endcase
    end
  end

endmodule
