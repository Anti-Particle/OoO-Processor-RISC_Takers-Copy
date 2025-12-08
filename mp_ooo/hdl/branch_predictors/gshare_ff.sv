module gshare_ff
import predictor_types::*;
(
  input  logic          clk,
  input  logic          rst,


  input  logic          branch_resolved,
  input  logic          resolution_result,
  input  logic [31:0]   resolution_pc,

  input  logic [31:0]   current_pc,
  input  logic          requesting_prediction,
  output logic          current_prediction,

  input  logic          branch_mispredict
);

  logic [9:0] speculative_global_history;
  logic [9:0] real_global_history;

  logic [9:0] read_index;
  logic [9:0] write_index;

  fsm_predictor_state pattern_history_table [1024];

  assign read_index = current_pc[11:2] ^ speculative_global_history;
  assign write_index = resolution_pc[11:2] ^ real_global_history;

  assign current_prediction = (pattern_history_table[read_index] == weakly_taken) ||
                              (pattern_history_table[read_index] == strongly_taken);

  logic gated_clk0, gated_clk1;
  assign gated_clk0 = (clk & (rst | branch_mispredict | requesting_prediction));
  assign gated_clk1 = (clk & (rst | branch_resolved));

  always_ff @(posedge clk) begin
    if(rst)
      speculative_global_history <= '0;
    else if(branch_mispredict)
      speculative_global_history <= real_global_history;
    else if(requesting_prediction)
      speculative_global_history <= {speculative_global_history[8:0], current_prediction};
  end 

  always_ff @(posedge clk) begin
    if(rst)
      real_global_history <= '0;
    else if(branch_resolved)
      real_global_history <= {real_global_history[8:0], resolution_result};
  end

  always_ff @(posedge gated_clk1) begin
    if(rst) begin
      for(integer unsigned i = 0; i < 1024; i++) begin
        pattern_history_table[i] <= weakly_taken;
      end
    end
    else if(branch_resolved) begin
      unique case(pattern_history_table[write_index])
        strongly_not_taken: begin
          if(resolution_result)
            pattern_history_table[write_index] <= weakly_not_taken;
          else
            pattern_history_table[write_index] <= strongly_not_taken;
        end
        weakly_not_taken: begin
          if(resolution_result)
            pattern_history_table[write_index] <= weakly_taken;
          else
            pattern_history_table[write_index] <= strongly_not_taken;
        end
        weakly_taken: begin
          if(resolution_result)
            pattern_history_table[write_index] <= strongly_taken;
          else
            pattern_history_table[write_index] <= weakly_not_taken;
        end
        strongly_taken: begin
          if(resolution_result)
            pattern_history_table[write_index] <= strongly_taken;
          else
            pattern_history_table[write_index] <= weakly_taken;
        end
        default: begin
          pattern_history_table[write_index] <= strongly_not_taken;
        end
      endcase
    end
  end
  
endmodule
