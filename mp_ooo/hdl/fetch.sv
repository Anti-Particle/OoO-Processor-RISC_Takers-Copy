module fetch
(
  input logic clk,
  input logic rst,
  input logic [255:0] ufp_line,
  //input logic [31:0]  ufp_rdata,
  input logic ufp_resp,
  input logic fetch_stall,
  input logic [31:0] pc,
  input logic [31:0] pc_next,

  output logic [3:0] ufp_rmask,
  output logic [31:0] ufp_addr,
  output logic [31:0] instr,
  output logic [31:0] instr_address,
  output logic instr_valid,
  output logic cache_mem_stall
);

    logic [26:0] linebuffer_address;
    logic [255:0] linebuffer_data;
    logic linebuffer_valid;

    // linebuffer logic
    always_ff @(posedge clk) begin
        if(rst) begin
            linebuffer_address <= '0;
            linebuffer_data <= '0;
            linebuffer_valid <= '0;
        end
        else if(ufp_resp) begin
            linebuffer_address <= ufp_addr[31:5];
            linebuffer_data <= ufp_line;
            linebuffer_valid <= 1'b1;
        end
    end

    always_comb begin
        ufp_addr = {pc_next[31:5], 5'b00000};
        ufp_rmask = '0;
        instr = '0;
        instr_valid = '0;
        instr_address = '0;
        cache_mem_stall = 1'b1;
        if(linebuffer_valid && linebuffer_address == pc[31:5]) begin  // Data is in linebuffer, read from it
            instr = linebuffer_data[pc[4:2] * 32 +: 32];
            instr_address = pc; // Is this necessary?
            instr_valid = 1'b1;
            cache_mem_stall = 1'b0;
        end
        else if (!fetch_stall) begin    // If not stalling, make a cache request
            ufp_rmask = 4'b1111;
        end
    end

endmodule : fetch