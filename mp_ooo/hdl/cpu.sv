module cpu
import rv32i_types::*;
import centralized_params::*;
(
    input   logic               clk,
    input   logic               rst,

    output  logic   [31:0]      bmem_addr,
    output  logic               bmem_read,
    output  logic               bmem_write,
    output  logic   [63:0]      bmem_wdata,
    input   logic               bmem_ready,

    input   logic   [31:0]      bmem_raddr,
    input   logic   [63:0]      bmem_rdata,
    input   logic               bmem_rvalid
);

  logic   [31:0]  ufp_addr;
  logic   [3:0]   ufp_rmask;
  logic   [3:0]   ufp_wmask;
  logic   [31:0]  ufp_rdata;
  logic   [31:0]  ufp_wdata;
  logic           ufp_resp;

  logic [31:0] pc;
  logic [31:0] pc_next;

  logic [31:0] instr;
  logic [63:0] instruction_queue_i;
  logic instr_valid;
  logic fetch_stall;
  logic cache_mem_stall;

  logic [63:0] decode_instr;
  logic decode_valid;
  id_rn_t id_rn_reg, id_rn_reg_next;
  logic empty;
  logic decode_stall;

  ex_wb_t ex_wb_reg, ex_wb_reg_next;
  ex_wb_t mult_out, branch_out, mem_out, alu_out;   // Outputs of functional units, assume set at same clock cycle as when unit output is ready

  logic stall_branch, stall_mem, stall_alu; // Backpressure from writeback if selecting other functional unit - reg should hold value

  // Will need from cache
  logic [255:0] ufp_line;
  logic dfp_resp;

  assign ufp_wmask = '0;
  assign ufp_wdata = '0;

  assign dfp_resp = '0;
  assign decode_valid = 1'b1; // For now assume can always, will not necessarily be true due to hardware (link to decode stall)
  
  assign mult_out = '0; // Will eventually be output of functional unit
  assign branch_out = '0; // Will eventually be output of functional unit
  assign mem_out = '0;  // Will eventually be output of functional unit
  assign alu_out = '0;  // Will eventually be output of functional unit

  // Reservation Stations wires for Issue
  logic                         alu1_rsqueue_we;
  logic [ALU1_RES_Q_WIDTH-1:0]  alu1_rsqueue_wdata;
  logic                         alu1_rsqueue_re;
  logic [ALU1_RES_Q_WIDTH-1:0]  alu1_rsqueue_rdata;
  logic                         alu1_rsqueue_full;
  logic                         alu1_rsqueue_empty;


  logic issue_stall;

  cache_with_serdes cache(.*);

  always_comb begin
    if(rst) begin
      pc_next = pc;
    end
    else begin
      pc_next = pc + 'd4;
    end
  end

  always_ff @(posedge clk) begin
    if (rst) begin
      pc    <= 32'haaaaa000;
      id_rn_reg <= '0;
      ex_wb_reg <= '0;
    end
    else begin
      id_rn_reg <= id_rn_reg_next;
      ex_wb_reg <= ex_wb_reg_next;
    if(cache_mem_stall) begin
      pc <= pc;
    end
      else begin
        pc <= pc_next;
      end
    end
  end

  fetch fetch(
    //inputs
    .clk(clk),
    .rst(rst),
    .ufp_line(ufp_line),
    //.ufp_rdata(dfp_rdata),
    .ufp_resp(ufp_resp),
    .fetch_stall(fetch_stall),
    .pc(pc),
    .pc_next(pc_next),
    
    // outputs
    .ufp_rmask(ufp_rmask),
    .ufp_addr(ufp_addr),
    .instr(instr),
    .instr_valid(instr_valid),
    .cache_mem_stall(cache_mem_stall)
  );

  assign instruction_queue_i = {instr, pc};

  buffer_queue #(.WIDTH(64)) instruction_queue(
    .clk(clk),
    .rst(rst),
    .we(instr_valid),
    .wdata(instruction_queue_i),
    .re(decode_valid),
    .rdata(decode_instr),
    .full(fetch_stall),
    .empty(empty)
  );

  assign decode_stall = ~empty;  // Eventually use comb. logic if decode needs to stall for any reason (hardware full, etc.)

  decode decode(
    .instr(decode_instr[63:32]),
    .pc(decode_instr[31:0]),  // change to instr_pc eventually
    .decode_stall(decode_stall),
    .decode_reg(id_rn_reg_next)
  );

  issue issue(
    .rn_is_in           (id_rn_reg),
    .alu1_rsqueue_we    (alu1_rsqueue_we),
    .alu1_rsqueue_wdata (alu1_rsqueue_wdata),
    .alu1_rsqueue_full  (alu1_rsqueue_full)
  );

  execute execute(
    .alu1_rsqueue_re    (alu1_rsqueue_re),
    .alu1_rsqueue_rdata (alu1_rsqueue_rdata),
    .alu1_rsqueue_empty (alu1_rsqueue_empty)
  );

  buffer_queue #(
    .DEPTH(ALU1_RES_Q_DEPTH),
    .WIDTH(ALU1_RES_Q_WIDTH))
  alu1_reservation_queue(
    .clk      (clk),
    .rst      (rst),

    .we       (alu1_rsqueue_we),
    .wdata    (alu1_rsqueue_wdata),
    .re       (alu1_rsqueue_re),
    .rdata    (alu1_rsqueue_rdata),
    .full     (alu1_rsqueue_full),
    .empty    (alu1_rsqueue_empty)
  );

  ex_wb_bus ex_wb_bus(
    .mult_out(mult_out),
    .branch_out(branch_out),
    .mem_out(mem_out),
    .alu_out(alu_out),
    .stall_branch(stall_branch),
    .stall_mem(stall_mem),
    .stall_alu(stall_alu),
    .ex_wb_reg_next(ex_wb_reg_next)
  );

endmodule : cpu
