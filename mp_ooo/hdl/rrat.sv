module rrat_regfile
import centralized_params::*;
(
  input logic         clk,
  input logic         rst,
  input logic         rrat_enable0,
  input logic [PADDR_WIDTH-1:0]   new_paddr0,
  input logic [4:0]   rd0,
  output logic [PADDR_WIDTH-1:0]  old_paddr0,
  input logic         rrat_enable1,
  input logic [PADDR_WIDTH-1:0]   new_paddr1,
  input logic [4:0]   rd1,
  output logic [PADDR_WIDTH-1:0]  old_paddr1,
  output logic [PADDR_WIDTH-1:0] rrat_data[32]

);
  logic   [PADDR_WIDTH-1:0]  data [32];  // paramaterize number of regs    // 6 bits data - + PRF index (paramaterize)
  logic   [PADDR_WIDTH-1:0] data_next[32];
  always_comb begin
    data_next = data;
    if(rrat_enable0) begin
      data_next[rd0] = new_paddr0;
    end
    if(rrat_enable1) begin
      data_next[rd1] = new_paddr1;
    end
  end
  
  assign rrat_data = data_next;

  always_comb begin
    old_paddr0 = data[rd0];
    if(rd0 == rd1 && rrat_enable0 && rrat_enable1) begin
      old_paddr1 = new_paddr0;
    end
    else begin
      old_paddr1 = data[rd1];
    end
  end

  always_ff @(posedge clk) begin
      if (rst) begin
        // for loop would be cleaner, but was having warning issues
        // for i = 0 to DEPTH - 1
          data[0]  <= 6'd0;
          data[1]  <= 6'd1;
          data[2]  <= 6'd2; 
          data[3]  <= 6'd3;
          data[4]  <= 6'd4;
          data[5]  <= 6'd5;
          data[6]  <= 6'd6;
          data[7]  <= 6'd7;
          data[8]  <= 6'd8;
          data[9]  <= 6'd9;
          data[10] <= 6'd10;
          data[11] <= 6'd11;
          data[12] <= 6'd12;
          data[13] <= 6'd13;
          data[14] <= 6'd14;
          data[15] <= 6'd15;
          data[16] <= 6'd16;
          data[17] <= 6'd17;
          data[18] <= 6'd18;
          data[19] <= 6'd19;
          data[20] <= 6'd20;
          data[21] <= 6'd21;
          data[22] <= 6'd22;
          data[23] <= 6'd23;
          data[24] <= 6'd24;
          data[25] <= 6'd25;
          data[26] <= 6'd26;
          data[27] <= 6'd27;
          data[28] <= 6'd28;
          data[29] <= 6'd29;
          data[30] <= 6'd30;
          data[31] <= 6'd31;
      end else 
        if (rrat_enable0 && !(rrat_enable1 && rd0 == rd1)) begin
          data[rd0] <= new_paddr0;
        end
        if(rrat_enable1) begin
          data[rd1] <= new_paddr1;
        end
  end

endmodule : rrat_regfile
