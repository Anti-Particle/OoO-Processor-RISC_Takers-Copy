module fetch
import rv32i_types::*;
(
  input logic clk,
  input logic rst,
  
  input logic fetch_stall,
  input logic [31:0] pc,
//   input logic [31:0] pc_next,
  input logic [63:0] order,
  input logic current_prediction,
  input logic almost_full,

//   input logic [63:0] ufp_rdata,
  

  output i_queue_t i_queue_input0,
  output i_queue_t i_queue_input1,
  output logic instr0_valid,
  output logic instr1_valid,

  input logic branch_mispredict,
  output logic jal_detected,
  output logic [31:0] jal_new_pc,

  output logic [31:0]   ufp_addr,
  output logic          ufp_read,
  input  logic          ufp_resp,
  input  logic [255:0]  ufp_line,
  input  logic [31:0]   inst_addr_latch,
  input  logic          icache_ready,
  output logic          cache_mem_stall,

  output logic          requesting_prediction,

  output logic        spec_push,
  output logic [31:0] spec_push_addr,
  output logic        spec_pop,
  input  logic [31:0] spec_pop_addr,
  input  logic        spec_empty,
  input  logic        spec_full,

//   output logic [4:0]  raddr_predict,
//   input  logic [31:0] register_predicted_jump_target,

  input  i_queue_t        last_inst
);

    instr_t instruction;
    logic [31:0] imm;
    logic [20:0] jal_imm;

    instr_t instruction1;
    logic [31:0] imm1;
    logic [20:0] jal_imm1;

    logic [26:0] linebuffer_address;
    logic [255:0] linebuffer_data;
    logic linebuffer_valid;

    logic [31:0] pc_plus;
    assign pc_plus = pc + 32'd4;


    logic [31:0] ufp_addr_hold;
    logic        just_requested;

    always_ff @(posedge clk) begin
        if(rst || branch_mispredict) begin
            linebuffer_address <= '0;
            linebuffer_data <= '0;
            linebuffer_valid <= '0;
        end
        else if(ufp_resp && ufp_addr_hold[5:0] == inst_addr_latch[5:0]) begin
            linebuffer_address <= ufp_addr_hold[31:5];
            linebuffer_data <= ufp_line;
            linebuffer_valid <= 1'b1;
        end
    end

    always_ff @(posedge clk) begin
        if(rst || branch_mispredict)
            ufp_addr_hold  <= '0;
        else if(ufp_read)
            ufp_addr_hold <= ufp_addr;
    end

    always_ff @(posedge clk) begin
        if(rst || branch_mispredict)
            just_requested <= 1'b0;
        else if(ufp_resp)
            just_requested <= 1'b0;
        else if(ufp_read)
            just_requested <= 1'b1;
    end

    // linebuffer logic

    // If incoming instruction is a jal, automatically adjust pc to new pc from target
    // No longer branch_mispredict for jal
    always_comb begin
        ufp_addr = {pc[31:5], 5'b00000};
        // ufp_addr = pc_next;
        ufp_read = '0;
        // ufp_read = icache_ready;
        i_queue_input0 = '0;
        instr0_valid = '0;
        i_queue_input1 = '0;
        instr1_valid = '0;
        cache_mem_stall = 1'b1;
        jal_detected = '0;
        jal_new_pc = 'x;
        imm = 'x;

        spec_push = '0;
        spec_push_addr = 'x;
        spec_pop = '0;

        requesting_prediction = '0;

        // raddr_predict = 'x;

        if(branch_mispredict) begin
            instr0_valid = '0;
            instr1_valid = '0;
            cache_mem_stall = 1'b1;
        end
        else begin
            if(linebuffer_valid && linebuffer_address == pc[31:5]) begin  // Data is in linebuffer, read from it
            // if(ufp_resp && (ufp_addr_hold == inst_addr_latch)) begin
            // First instruction
                logic [7:0] idx;
                idx = {pc[4:2], 5'b00000};
                i_queue_input0.instr = linebuffer_data[idx +: 32];
                // i_queue_input0.instr = ufp_rdata[31:0];
                i_queue_input0.pc = pc; 

                // if(linebuffer_address == pc_plus[31:5] && !jal_detected && !almost_full)
                //   i_queue_input0.pc_next = pc_next - 32'd4;
                // else
                i_queue_input0.pc_next = pc_plus;
                  
                i_queue_input0.order = order;
                instr0_valid = 1'b1;
                instruction = i_queue_input0.instr;
                // raddr_predict = instruction[19:15];
                if(instruction.j_type.opcode == 7'b1101111) begin        // JAL
                    jal_detected = 1'b1;
                    imm = {{12{instruction[31]}}, instruction[19:12], instruction[20], instruction[30:21], 1'b0};
                    jal_imm = imm[20:0];
                    jal_new_pc = pc + {{11{jal_imm[20]}}, jal_imm[20:1], 1'b0};

                    if((instruction.j_type.rd == 5'd1 || instruction.j_type.rd == 5'd5) && !spec_full && !fetch_stall) begin
                      spec_push = 1'b1;
                      spec_push_addr = pc_plus;
                    end
                end
                else if(instruction.i_type.opcode == op_jalr) begin
                    if((instruction.i_type.rd == 5'd1 || instruction.i_type.rd == 5'd5) && (instruction.i_type.rs1 != 5'd1 && instruction.i_type.rs1 != 5'd5) && !spec_full && !fetch_stall) begin // PUSH
                      spec_push = 1'b1;
                      spec_push_addr = pc_plus;
                      // Speculative Jump
                      if (last_inst.instr[6:0] == op_auipc) begin
                        jal_detected = 1'b1;
                        imm = {{20{instruction[31]}}, instruction.i_type.i_imm};
                        jal_new_pc = (last_inst.pc + {last_inst.instr[31:12], 12'b0}) + imm;
                        i_queue_input0.pc_next = jal_new_pc;
                        i_queue_input0.branch_prediction = 1'b1;
                      end
                    end
                    else if((instruction.i_type.rd != 5'd1 && instruction.i_type.rd != 5'd5) && (instruction.i_type.rs1 == 5'd1 || instruction.i_type.rs1 == 5'd5) && !spec_empty && !fetch_stall) begin // POP
                      spec_pop = 1'b1;

                      jal_detected = 1'b1;
                      imm = {{20{instruction[31]}}, instruction.i_type.i_imm};
                      jal_new_pc = spec_pop_addr + imm;

                      i_queue_input0.pc_next = jal_new_pc;
                      i_queue_input0.branch_prediction = 1'b1;
                    end
                    else if((instruction.i_type.rd == 5'd1 || instruction.i_type.rd == 5'd5) && (instruction.i_type.rs1 == 5'd1 || instruction.i_type.rs1 == 5'd5) && !fetch_stall) begin
                        if (instruction.i_type.rd == instruction.i_type.rs1 && !spec_full) begin // PUSH
                            spec_push = 1'b1;
                            spec_push_addr = pc_plus;
                            // Speculative Jump
                            if (last_inst.instr[6:0] == op_auipc) begin
                                jal_detected = 1'b1;
                                imm = {{20{instruction[31]}}, instruction.i_type.i_imm};
                                jal_new_pc = (last_inst.pc + {last_inst.instr[31:12], 12'b0}) + imm;
                                i_queue_input0.pc_next = jal_new_pc;
                                i_queue_input0.branch_prediction = 1'b1;
                            end
                        end
                        else if (!spec_empty) begin // POP, then PUSH
                            spec_push = 1'b1;
                            spec_push_addr = pc_plus;

                            spec_pop = 1'b1;

                            jal_detected = 1'b1;
                            imm = {{20{instruction[31]}}, instruction.i_type.i_imm};
                            jal_new_pc = spec_pop_addr + imm;

                            i_queue_input0.pc_next = jal_new_pc;
                            i_queue_input0.branch_prediction = 1'b1;
                        end
                    end
                    else begin
                        // Speculative Jump
                        if (last_inst.instr[6:0] == op_auipc) begin
                            jal_detected = 1'b1;
                            imm = {{20{instruction[31]}}, instruction.i_type.i_imm};
                            jal_new_pc = (last_inst.pc + {last_inst.instr[31:12], 12'b0}) + imm;
                            i_queue_input0.pc_next = jal_new_pc;
                            i_queue_input0.branch_prediction = 1'b1;
                        end
                    end
                end
                else if(instruction.j_type.opcode == op_br) begin
                    requesting_prediction = 1'b1;
                    imm = {{20{instruction[31]}}, instruction[7], instruction[30:25], instruction[11:8], 1'b0};

                    if(current_prediction) begin
                        jal_detected = 1'b1;
                        jal_new_pc = pc + imm;
                        i_queue_input0.branch_prediction = 1'b1;
                    end
                end


                // Second instruction

                // if(linebuffer_address == pc_next[31:5] && !jal_detected && !almost_full) begin
                //     logic [7:0] idx1;
                //     idx1 = {pc_next[4:2], 5'b00000};
                //     i_queue_input1.instr = linebuffer_data[idx1 +: 32];
                //     i_queue_input1.pc = pc_next; // Is this necessary?
                //     i_queue_input1.pc_next = pc_next + 'd4;
                //     i_queue_input1.order = order + 1;
                //     instr1_valid = 1'b1;
                //     instruction1 = i_queue_input1.instr;
                //     if(instruction1.j_type.opcode == 7'b1101111) begin        // JAL
                //         jal_detected = 1'b1;
                //         imm1 = {{12{instruction1[31]}}, instruction1[19:12], instruction1[20], instruction1[30:21], 1'b0};
                //         jal_imm1 = imm1[20:0];
                //         jal_new_pc = pc_next + {{11{jal_imm1[20]}}, jal_imm1[20:1], 1'b0};
                //     end
                // end

                if(linebuffer_address == pc_plus[31:5] && !jal_detected && !almost_full) begin
                // if(ufp_addr_hold[4:0] <= 5'd24 && !jal_detected && !almost_full) begin
                //   i_queue_input1.instr = ufp_rdata[63:32];
                  logic [7:0] idx1;
                  idx1 = {pc_plus[4:2], 5'b00000};
                  i_queue_input1.instr = linebuffer_data[idx1 +: 32];
                  i_queue_input1.pc = pc + 'd4; 
                  i_queue_input1.pc_next = pc_plus + 32'd4;
                  i_queue_input1.order = order + 1;
                  instruction1 = i_queue_input1.instr;
                  if((instruction1.j_type.opcode != op_br && instruction1.j_type.opcode != op_jal && instruction1.j_type.opcode != op_jalr)) begin
                    instr1_valid = 1'b1;
                    if(instruction1.j_type.opcode == 7'b1101111) begin        // JAL
                        jal_detected = 1'b1;
                        imm1 = {{12{instruction1[31]}}, instruction1[19:12], instruction1[20], instruction1[30:21], 1'b0};
                        jal_imm1 = imm1[20:0];
                        jal_new_pc = pc + 32'd4 + {{11{jal_imm1[20]}}, jal_imm1[20:1], 1'b0};

                        // i_queue_input0.pc_next = pc + 32'd4;
                    end
                    else if(instruction.i_type.opcode == op_jalr) begin
                    end
                    else if(instruction1.j_type.opcode == op_br) begin
                    // requesting_prediction = 1'b1;
                    imm1 = {{20{instruction1[31]}}, instruction1[7], instruction1[30:25], instruction1[11:8], 1'b0};

                    if(current_prediction) begin
                        jal_detected = 1'b1;
                        jal_new_pc = pc_plus + imm1;
                        i_queue_input1.branch_prediction = 1'b1;
                        end
                    end
                  end
                //   else begin
                //     i_queue_input0.pc_next = pc_next;
                //   end
                end
                cache_mem_stall = 1'b0;
                instr1_valid = 1'b0;
            end

            else if (icache_ready && !fetch_stall && !just_requested && ((pc[31:5] != linebuffer_address) || !linebuffer_valid)) begin    // If not stalling, make a cache request
            // else begin
                ufp_read = 1'b1;
                cache_mem_stall = 1'b1;
            end
        end
    end

endmodule : fetch
