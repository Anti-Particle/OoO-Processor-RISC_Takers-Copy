module decode
import rv32i_types::*;
(   
    input i_queue_t i_queue_output0,
    input i_queue_t i_queue_output1,
    input logic decode_stall,   // If buffer empty or if no room for decode to send data anywhere
    input logic i_queue_almost_empty,
    output id_rn_t decode_reg0,
    output id_rn_t decode_reg1
);

instr_t decoded_instr0;
instr_t decoded_instr1;

always_comb begin
    decode_reg0 = '0;
    decode_reg1 = '0;
    if(!decode_stall) begin
        // instruction 0
        decode_reg0.valid = 1'b1;
        decode_reg0.pc = i_queue_output0.pc;
        decode_reg0.pc_next = i_queue_output0.pc_next;
        decode_reg0.order = i_queue_output0.order;
        decoded_instr0 = i_queue_output0.instr;
        decode_reg0.opcode = decoded_instr0.i_type.opcode;
        decode_reg0.instr = i_queue_output0.instr;

        unique case(decoded_instr0.i_type.opcode)
        op_lui: begin
            decode_reg0.imm = {decoded_instr0[31:12], 12'h000};
            decode_reg0.rd = decoded_instr0.i_type.rd;
        end
        op_auipc: begin
            decode_reg0.imm = {decoded_instr0[31:12], 12'h000};
            decode_reg0.rd = decoded_instr0.i_type.rd;
        end
        op_imm: begin
            decode_reg0.imm = {{21{decoded_instr0[31]}}, decoded_instr0[30:20]};
            decode_reg0.rd = decoded_instr0.i_type.rd;
            decode_reg0.rs1 = decoded_instr0.i_type.rs1;
            decode_reg0.funct3 = decoded_instr0.i_type.funct3;
            decode_reg0.funct7 = decoded_instr0.r_type.funct7;
        end
        op_reg: begin
            decode_reg0.rd = decoded_instr0.r_type.rd;
            decode_reg0.rs1 = decoded_instr0.r_type.rs1;
            decode_reg0.rs2 = decoded_instr0.r_type.rs2;
            decode_reg0.funct3 = decoded_instr0.r_type.funct3;
            decode_reg0.funct7 = decoded_instr0.r_type.funct7;
        end
        op_load: begin
            decode_reg0.imm = {{21{decoded_instr0[31]}}, decoded_instr0[30:20]};
            decode_reg0.rs1 = decoded_instr0.i_type.rs1;
            decode_reg0.funct3 = decoded_instr0.i_type.funct3;
            decode_reg0.rd = decoded_instr0.i_type.rd;
        end
        op_store: begin
            decode_reg0.imm = {{21{decoded_instr0[31]}}, decoded_instr0[30:25], decoded_instr0[11:7]};
            decode_reg0.rs2 = decoded_instr0.s_type.rs2;
            decode_reg0.rs1 = decoded_instr0.s_type.rs1;
            decode_reg0.funct3 = decoded_instr0.s_type.funct3;
        end
        op_jal: begin
            decode_reg0.imm = {{12{decoded_instr0[31]}}, decoded_instr0[19:12], decoded_instr0[20], decoded_instr0[30:21], 1'b0};
            decode_reg0.rd = decoded_instr0.j_type.rd;
        end
        op_jalr: begin
            decode_reg0.imm = {{21{decoded_instr0[31]}}, decoded_instr0[30:20]};
            decode_reg0.rs1 = decoded_instr0.i_type.rs1;
            decode_reg0.rd = decoded_instr0.i_type.rd;

            decode_reg0.branch_prediction = i_queue_output0.branch_prediction;
        end
        op_br: begin
            decode_reg0.imm = {{20{decoded_instr0[31]}}, decoded_instr0[7], decoded_instr0[30:25], decoded_instr0[11:8], 1'b0};
            decode_reg0.rs1 = decoded_instr0.s_type.rs1;
            decode_reg0.rs2 = decoded_instr0.s_type.rs2;
            decode_reg0.funct3 = decoded_instr0.s_type.funct3;

            decode_reg0.branch_prediction = i_queue_output0.branch_prediction;
        end
        default: begin
            decode_reg0 = '0;
        end
        endcase 

        // instruction 1 - if i queue not almost empty
        if(!i_queue_almost_empty) begin
            decode_reg1.valid = 1'b1;
            decode_reg1.pc = i_queue_output1.pc;
            decode_reg1.pc_next = i_queue_output1.pc_next;
            decode_reg1.order = i_queue_output1.order;
            decoded_instr1 = i_queue_output1.instr;
            decode_reg1.opcode = decoded_instr1.i_type.opcode;
            decode_reg1.instr = i_queue_output1.instr;

            unique case(decoded_instr1.i_type.opcode)
            op_lui: begin
                decode_reg1.imm = {decoded_instr1[31:12], 12'h000};
                decode_reg1.rd = decoded_instr1.i_type.rd;
            end
            op_auipc: begin
                decode_reg1.imm = {decoded_instr1[31:12], 12'h000};
                decode_reg1.rd = decoded_instr1.i_type.rd;
            end
            op_imm: begin
                decode_reg1.imm = {{21{decoded_instr1[31]}}, decoded_instr1[30:20]};
                decode_reg1.rd = decoded_instr1.i_type.rd;
                decode_reg1.rs1 = decoded_instr1.i_type.rs1;
                decode_reg1.funct3 = decoded_instr1.i_type.funct3;
                decode_reg1.funct7 = decoded_instr1.r_type.funct7;
            end
            op_reg: begin
                decode_reg1.rd = decoded_instr1.r_type.rd;
                decode_reg1.rs1 = decoded_instr1.r_type.rs1;
                decode_reg1.rs2 = decoded_instr1.r_type.rs2;
                decode_reg1.funct3 = decoded_instr1.r_type.funct3;
                decode_reg1.funct7 = decoded_instr1.r_type.funct7;
            end
            op_load: begin
                decode_reg1.imm = {{21{decoded_instr1[31]}}, decoded_instr1[30:20]};
                decode_reg1.rs1 = decoded_instr1.i_type.rs1;
                decode_reg1.funct3 = decoded_instr1.i_type.funct3;
                decode_reg1.rd = decoded_instr1.i_type.rd;
                // Set rmask
                
            end
            op_store: begin
                decode_reg1.imm = {{21{decoded_instr1[31]}}, decoded_instr1[30:25], decoded_instr1[11:7]};
                decode_reg1.rs2 = decoded_instr1.s_type.rs2;
                decode_reg1.rs1 = decoded_instr1.s_type.rs1;
                decode_reg1.funct3 = decoded_instr1.s_type.funct3;
                // Set wmask
            end
            op_jal: begin
                decode_reg1.imm = {{12{decoded_instr1[31]}}, decoded_instr1[19:12], decoded_instr1[20], decoded_instr1[30:21], 1'b0};
                decode_reg1.rd = decoded_instr1.j_type.rd;
            end
            op_jalr: begin
                decode_reg1.imm = {{21{decoded_instr1[31]}}, decoded_instr1[30:20]};
                decode_reg1.rs1 = decoded_instr1.i_type.rs1;
                decode_reg1.rd = decoded_instr1.i_type.rd;

                decode_reg1.branch_prediction = i_queue_output1.branch_prediction;
            end
            op_br: begin
                decode_reg1.imm = {{20{decoded_instr1[31]}}, decoded_instr1[7], decoded_instr1[30:25], decoded_instr1[11:8], 1'b0};
                decode_reg1.rs1 = decoded_instr1.s_type.rs1;
                decode_reg1.rs2 = decoded_instr1.s_type.rs2;
                decode_reg1.funct3 = decoded_instr1.s_type.funct3;
                decode_reg1.branch_prediction = i_queue_output1.branch_prediction;
            end
            default: begin
                decode_reg1 = '0;
            end
            endcase 
        end
    end
end
endmodule : decode
