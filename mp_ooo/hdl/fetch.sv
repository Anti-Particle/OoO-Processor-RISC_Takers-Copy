module fetch
import rv32i_types::*;
(
  input logic clk,
  input logic rst,
  input logic [255:0] ufp_line,
  input logic ufp_resp,
  input logic fetch_stall,
  input logic [31:0] pc,
  input logic [31:0] pc_next,
  input logic [63:0] order,
  input logic [31:0] inst_addr_latch,

  output logic [3:0] ufp_rmask,
  output logic [31:0] ufp_addr,
  output i_queue_t i_queue_input,
  output logic instr_valid,
  output logic cache_mem_stall,
  input logic comm_branch_taken
);

    logic [26:0] linebuffer_address;
    logic [255:0] linebuffer_data;
    logic linebuffer_valid;

    // linebuffer logic
    always_ff @(posedge clk) begin
        if(rst || comm_branch_taken) begin
            linebuffer_address <= '0;
            linebuffer_data <= '0;
            linebuffer_valid <= '0;
        end
        else if(ufp_resp && ufp_addr == inst_addr_latch) begin
            linebuffer_address <= ufp_addr[31:5];
            linebuffer_data <= ufp_line;
            linebuffer_valid <= 1'b1;
        end
    end

    always_comb begin
        ufp_addr = {pc[31:5], 5'b00000};
        ufp_rmask = '0;
        i_queue_input = '0;
        instr_valid = '0;
        cache_mem_stall = 1'b1;
        if(comm_branch_taken) begin
            instr_valid = '0;
            cache_mem_stall = 1'b1;
        end
        else begin
            if(linebuffer_valid && linebuffer_address == pc[31:5]) begin  // Data is in linebuffer, read from it
                logic [7:0] idx;
                idx = {pc[4:2], 5'b00000};
                i_queue_input.instr = linebuffer_data[idx +: 32];
                i_queue_input.pc = pc; // Is this necessary?
                i_queue_input.pc_next = pc_next;
                i_queue_input.order = order;
                instr_valid = 1'b1;
                cache_mem_stall = 1'b0;
            end
            else if (!fetch_stall && pc[4:0] == 5'b00000) begin    // If not stalling, make a cache request
                ufp_rmask = 4'b1111;
                cache_mem_stall = 1'b1;
            end
        end
    end

endmodule : fetch