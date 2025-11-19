module decode
import rv32i_types::*;
(   
    input i_queue_t i_queue_output,
    input logic decode_stall,   // If buffer empty or if no room for decode to send data anywhere
    output id_rn_t decode_reg
);

instr_t decoded_instr;

always_comb begin
    decode_reg = '0;
    if(!decode_stall) begin
        decode_reg.valid = 1'b1;
        decode_reg.pc = i_queue_output.pc;
        decode_reg.pc_next = i_queue_output.pc_next;
        decode_reg.order = i_queue_output.order;
        decoded_instr = i_queue_output.instr;
        decode_reg.opcode = decoded_instr.i_type.opcode;
        decode_reg.instr = i_queue_output.instr;

        unique case(decoded_instr.i_type.opcode)
        op_lui: begin
            decode_reg.imm = {decoded_instr[31:12], 12'h000};
            decode_reg.rd = decoded_instr.i_type.rd;
        end
        op_auipc: begin
            decode_reg.imm = {decoded_instr[31:12], 12'h000};
            decode_reg.rd = decoded_instr.i_type.rd;
        end
        op_imm: begin
            decode_reg.imm = {{21{decoded_instr[31]}}, decoded_instr[30:20]};
            decode_reg.rd = decoded_instr.i_type.rd;
            decode_reg.rs1 = decoded_instr.i_type.rs1;
            decode_reg.funct3 = decoded_instr.i_type.funct3;
            decode_reg.funct7 = decoded_instr.r_type.funct7;
        end
        op_reg: begin
            decode_reg.rd = decoded_instr.r_type.rd;
            decode_reg.rs1 = decoded_instr.r_type.rs1;
            decode_reg.rs2 = decoded_instr.r_type.rs2;
            decode_reg.funct3 = decoded_instr.r_type.funct3;
            decode_reg.funct7 = decoded_instr.r_type.funct7;
        end
        op_load: begin
            decode_reg.imm = {{21{decoded_instr[31]}}, decoded_instr[30:20]};
            decode_reg.rs1 = decoded_instr.i_type.rs1;
            decode_reg.funct3 = decoded_instr.i_type.funct3;
            decode_reg.rd = decoded_instr.i_type.rd;
        end
        op_store: begin
            decode_reg.imm = {{21{decoded_instr[31]}}, decoded_instr[30:25], decoded_instr[11:7]};
            decode_reg.rs2 = decoded_instr.s_type.rs2;
            decode_reg.rs1 = decoded_instr.s_type.rs1;
            decode_reg.funct3 = decoded_instr.s_type.funct3;
        end
        op_jal: begin
            decode_reg.imm = {{12{decoded_instr[31]}}, decoded_instr[19:12], decoded_instr[20], decoded_instr[30:21], 1'b0};
            decode_reg.rd = decoded_instr.j_type.rd;
        end
        op_jalr: begin
            decode_reg.imm = {{21{decoded_instr[31]}}, decoded_instr[30:20]};
            decode_reg.rs1 = decoded_instr.i_type.rs1;
            decode_reg.rd = decoded_instr.i_type.rd;
        end
        op_br: begin
            decode_reg.imm = {{20{decoded_instr[31]}}, decoded_instr[7], decoded_instr[30:25], decoded_instr[11:8], 1'b0};
            decode_reg.rs1 = decoded_instr.s_type.rs1;
            decode_reg.rs2 = decoded_instr.s_type.rs2;
            decode_reg.funct3 = decoded_instr.s_type.funct3;
        end
        default: begin
            decode_reg = '0;
        end
        endcase 
    end
end
endmodule : decode
