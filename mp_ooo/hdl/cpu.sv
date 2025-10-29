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

  logic [31:0] pc;
  logic [31:0] pc_next;

  // Cache CPU side signals
  logic   [31:0]  ufp_addr;
  logic   [3:0]   ufp_rmask;
  logic   [3:0]   ufp_wmask;
  logic   [31:0]  ufp_rdata;
  logic   [31:0]  ufp_wdata;
  logic           ufp_resp;
  logic [255:0] ufp_line;

  logic dfp_resp;

  // Instruction Queue signals
  logic [31:0] instr;
  logic [63:0] instruction_queue_i;
  logic instruction_queue_empty;
  logic instr_valid;

  // Decode signals
  logic [63:0] decode_instr;
  logic decode_valid;

  // Stage registers
  id_rn_t id_rn_reg, id_rn_reg_next;
  rn_is_t rn_is_reg, rn_is_reg_next; // From Rename to Isuue
  //Issue -> Queues -> Exec pulls from Queues, no Pipeline Reg
  ex_wb_t ex_wb_reg, ex_wb_reg_next;
  ex_wb_t mult_out, branch_out, mem_out, alu_out;   // Outputs of functional units, assume set at same clock cycle as when unit output is ready

  // Stall signals
  logic fetch_stall;
  logic cache_mem_stall;
  logic issue_stall;
  logic rob_rn_stall;
  logic rename_stall;
  logic decode_stall;
  logic fl_rn_stall;  // Free list is empty
  logic stall_branch, stall_mem, stall_alu; // Backpressure from writeback if selecting other functional unit - reg should hold value

  // ROB/RENAME LOGIC - TO BE IMPLEMENTED IN RENAME
  logic rn_rob_status;  // Set to 1 when wanting to allocate, otherwise 0, output from rename
  rob_type rn_rob_input;  // Output from rename, struct with necessary fields set
  assign rn_rob_input = '0; // until rename implemented
  assign rn_rob_status = '0; // until rename implemented

  logic fl_rn_valid;  // Input into free list, set when trying to pop value from free list
  logic [PADDR_WIDTH-1:0] fl_rn_paddr;  // output from free list, paddr for rename to use
  
  assign fl_rn_valid = '0;  // Until rename implemented
  assign rename_stall = rob_rn_stall || fl_rn_stall;  // Could be other reasons that rename stalls?

  // Writeback signals
  logic [ROB_ADDR_WIDTH-1:0] wb_rob_index;
  logic wb_rob_status;
  logic [PADDR_WIDTH-1:0] wb_rd_paddr;
  logic [31:0] wb_rd_data;
  logic wb_rd_status;

  // WB/ROB signals
  logic [ROB_ADDR_WIDTH:0] rn_rob_index;    // Index used in ROB, need to send propagate from rename down for later use
  logic commit_rob_status;  // Use comb logic to determine if should be high (look at head data)
  rob_type commit_rob_output;  // Head of ROB

  // Commit signals
  logic comm_rrat_valid;
  logic [PADDR_WIDTH-1:0] comm_rrat_pdest;
  logic [4:0] comm_rrat_rd;
  logic rrat_fl_valid;
  logic [PADDR_WIDTH-1:0] rrat_fl_paddr;

  assign ufp_wmask = '0;  // Not writing to cache
  assign ufp_wdata = '0;  // Not writing to cache

  assign dfp_resp = '0;
  assign decode_valid = 1'b1; // For now assume can always, will not necessarily be true due to hardware (link to decode stall)
  
  assign mult_out = '0; // Will eventually be output of functional unit
  // To test WB -> Commit
  // always_comb begin
  //   mult_out.valid = 1'b1;
  //   mult_out.rd_v = 32'h0004;
  //   mult_out.pdest = 6'b101010;
  //   mult_out.rd = 5'b00011;
  //   mult_out.rob_index = 5'b00000;
  // end
  assign branch_out = '0; // Will eventually be output of functional unit
  assign mem_out = '0;  // Will eventually be output of functional unit
  assign alu_out = '0;  // Will eventually be output of functional unit

  // Reservation Stations wires for Issue
  // ALU1
  logic                                    alu1_rsqueue_we;
  logic [ALU1_RES_Q_WIDTH-1:0]             alu1_rsqueue_wdata;
  logic                                    alu1_rsqueue_re;
  logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] alu1_rsqueue_read_index;
  logic [ALU1_RES_Q_WIDTH-1:0]             alu1_rsqueue_rdata;
  logic                                    alu1_rsqueue_full;
  logic                                    alu1_rsqueue_empty;
  // MUL1
  logic                         mul1_rsqueue_we;
  logic [MUL1_RES_Q_WIDTH-1:0]  mul1_rsqueue_wdata;
  logic                         mul1_rsqueue_re;
  logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] mul1_rsqueue_read_index;
  logic [MUL1_RES_Q_WIDTH-1:0]  mul1_rsqueue_rdata;
  logic                         mul1_rsqueue_full;
  logic                         mul1_rsqueue_empty;
  // DIV1
  logic                         div1_rsqueue_we;
  logic [DIV1_RES_Q_WIDTH-1:0]  div1_rsqueue_wdata;
  logic                         div1_rsqueue_re;
  logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] div1_rsqueue_read_index;
  logic [DIV1_RES_Q_WIDTH-1:0]  div1_rsqueue_rdata;
  logic                         div1_rsqueue_full;
  logic                         div1_rsqueue_empty;
  // BR1
  logic                         br1_rsqueue_we;
  logic [BR1_RES_Q_WIDTH-1:0]   br1_rsqueue_wdata;
  logic                         br1_rsqueue_re;
  logic [$clog2(ALU1_RES_Q_DEPTH) - 1 : 0] br1_rsqueue_read_index;
  logic [BR1_RES_Q_WIDTH-1:0]   br1_rsqueue_rdata;
  logic                         br1_rsqueue_full;
  logic                         br1_rsqueue_empty;

  //EXECUTE
  logic [1:0] alu1_rsqueue_ready_output[ALU1_RES_Q_DEPTH];
  logic [1:0] mul1_rsqueue_ready_output[ALU1_RES_Q_DEPTH];
  logic [1:0] div1_rsqueue_ready_output[ALU1_RES_Q_DEPTH];
  logic [1:0] br1_rsqueue_ready_output [ALU1_RES_Q_DEPTH];

  logic alu1_rsqueue_valid_outputs[ALU1_RES_Q_DEPTH];
  logic mul1_rsqueue_valid_outputs[ALU1_RES_Q_DEPTH];
  logic div1_rsqueue_valid_outputs[ALU1_RES_Q_DEPTH];
  logic br1_rsqueue_valid_outputs [ALU1_RES_Q_DEPTH];

  cache_with_serdes cache(.*);

  assign rn_is_reg_next = '0;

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
      rn_is_reg <= '0;
    end
    else begin
      id_rn_reg <= id_rn_reg_next;
      ex_wb_reg <= ex_wb_reg_next;
      rn_is_reg <= rn_is_reg_next;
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
    .empty(instruction_queue_empty)
  );

  assign decode_stall = ~instruction_queue_empty;  // Eventually use comb. logic if decode needs to stall for any reason (hardware full, etc.)

  decode decode(
    .instr(decode_instr[63:32]),
    .pc(decode_instr[31:0]),  // change to instr_pc eventually
    .decode_stall(decode_stall),
    .decode_reg(id_rn_reg_next)
  );

  //=========================================================================
  //        IN-ORDER ---> OUT_OF_ORDER
  //=========================================================================
  issue issue(
    .rn_is_in           (rn_is_reg),

    .alu1_rsqueue_we    (alu1_rsqueue_we),
    .alu1_rsqueue_wdata (alu1_rsqueue_wdata),
    .alu1_rsqueue_full  (alu1_rsqueue_full),

    .mul1_rsqueue_we    (mul1_rsqueue_we),
    .mul1_rsqueue_wdata (mul1_rsqueue_wdata),
    .mul1_rsqueue_full  (mul1_rsqueue_full),

    .div1_rsqueue_we    (div1_rsqueue_we),
    .div1_rsqueue_wdata (div1_rsqueue_wdata),
    .div1_rsqueue_full  (div1_rsqueue_full),

    .br1_rsqueue_we    (br1_rsqueue_we),
    .br1_rsqueue_wdata (br1_rsqueue_wdata),
    .br1_rsqueue_full  (br1_rsqueue_full),

    .issue_stall        (issue_stall)
  );

  // for lint

  logic [31:0]  br1_pdata1;
  logic [31:0]  br1_pdata2;
  logic [31:0]  div1_pdata1;
  logic [31:0]  div1_pdata2;
  logic [31:0]  mul1_pdata1;
  logic [31:0]  mul1_pdata2;
  logic [31:0]  alu1_pdata1;
  logic [31:0]  alu1_pdata2;
  logic br1_writeback_busy;
  logic div1_writeback_busy;
  logic mul1_writeback_busy;
  logic alu1_writeback_busy;

  assign br1_pdata1 = '0;
  assign br1_pdata2 = '0;
  assign div1_pdata1 = '0;
  assign div1_pdata2 = '0;
  assign mul1_pdata1 = '0;
  assign mul1_pdata2 = '0;
  assign alu1_pdata1 = '0;
  assign alu1_pdata2 = '0;
  assign br1_writeback_busy = '0;
  assign div1_writeback_busy = '0;
  assign mul1_writeback_busy = '0;
  assign alu1_writeback_busy = '0;

  execute execute(
    .clk                       (clk),
    .rst                       (rst),

    .alu1_rsqueue_re           (alu1_rsqueue_re),
    .alu1_rsqueue_read_index   (alu1_rsqueue_read_index),
    .alu1_rsqueue_rdata        (alu1_rsqueue_rdata),
    .alu1_rsqueue_empty        (alu1_rsqueue_empty),
    .alu1_rsqueue_ready_input  (alu1_rsqueue_ready_output),
    .alu1_rsqueue_valid_inputs (alu1_rsqueue_valid_outputs),

    .alu1_pdata1(alu1_pdata1),
    .alu1_pdata2(alu1_pdata2),
    .alu1_writeback_busy(alu1_writeback_busy),

    .mul1_rsqueue_re           (mul1_rsqueue_re),
    .mul1_rsqueue_read_index   (mul1_rsqueue_read_index),
    .mul1_rsqueue_rdata        (mul1_rsqueue_rdata),
    .mul1_rsqueue_empty        (mul1_rsqueue_empty),
    .mul1_rsqueue_ready_input  (mul1_rsqueue_ready_output),
    .mul1_rsqueue_valid_inputs (mul1_rsqueue_valid_outputs),

    .mul1_pdata1(mul1_pdata1),
    .mul1_pdata2(mul1_pdata2),
    .mul1_writeback_busy(mul1_writeback_busy),

    .div1_rsqueue_re           (div1_rsqueue_re),
    .div1_rsqueue_read_index   (div1_rsqueue_read_index),
    .div1_rsqueue_rdata        (div1_rsqueue_rdata),
    .div1_rsqueue_empty        (div1_rsqueue_empty),
    .div1_rsqueue_ready_input  (div1_rsqueue_ready_output),
    .div1_rsqueue_valid_inputs (div1_rsqueue_valid_outputs),

    .div1_pdata1(div1_pdata1),
    .div1_pdata2(div1_pdata2),
    .div1_writeback_busy(div1_writeback_busy),

    .br1_rsqueue_re            (br1_rsqueue_re),
    .br1_rsqueue_read_index   (br1_rsqueue_read_index),
    .br1_rsqueue_rdata         (br1_rsqueue_rdata),
    .br1_rsqueue_empty         (br1_rsqueue_empty),
    .br1_rsqueue_ready_input   (br1_rsqueue_ready_output),
    .br1_rsqueue_valid_inputs  (br1_rsqueue_valid_outputs),

    .br1_pdata1(br1_pdata1),
    .br1_pdata2(br1_pdata2),
    .br1_writeback_busy(br1_writeback_busy)
  );

  

  improved_reservation_queue #(
    .DEPTH(ALU1_RES_Q_DEPTH),
    .WIDTH(ALU1_RES_Q_WIDTH))
  alu1_reservation_queue(
    .clk           (clk),
    .rst           (rst),

    .we            (alu1_rsqueue_we), //Issue
    .wdata         (alu1_rsqueue_wdata),
    .re            (alu1_rsqueue_re), //Execute
    .read_index    (alu1_rsqueue_read_index),
    .rdata         (alu1_rsqueue_rdata),

    .full          (alu1_rsqueue_full), //Issue
    .not_ready     (alu1_rsqueue_empty), //Execute

    .paddr_index   (wb_rd_paddr),  //Writeback - Needs changed
    .index_enable  (wb_rd_status), //Writeback - Needs changed

    .ready_output  (alu1_rsqueue_ready_output), //Execute
    .valid_signals (alu1_rsqueue_valid_outputs)
  );

  improved_reservation_queue #(
    .DEPTH(MUL1_RES_Q_DEPTH),
    .WIDTH(MUL1_RES_Q_WIDTH))
  mul1_reservation_queue(
    .clk           (clk),
    .rst           (rst),

    .we            (mul1_rsqueue_we),
    .wdata         (mul1_rsqueue_wdata),
    .re            (mul1_rsqueue_re),
    .read_index    (mul1_rsqueue_read_index),
    .rdata         (mul1_rsqueue_rdata),
    .paddr_index   (wb_rd_paddr),  //Writeback - Needs changed
    .index_enable  (wb_rd_status), //Writeback - Needs changed
    .full          (mul1_rsqueue_full),
    .not_ready     (mul1_rsqueue_empty),
    .ready_output  (mul1_rsqueue_ready_output),
    .valid_signals (mul1_rsqueue_valid_outputs)
  );

  improved_reservation_queue #(
    .DEPTH(DIV1_RES_Q_DEPTH),
    .WIDTH(DIV1_RES_Q_WIDTH))
  div1_reservation_queue(
    .clk           (clk),
    .rst           (rst),

    .we            (div1_rsqueue_we),
    .wdata         (div1_rsqueue_wdata),
    .re            (div1_rsqueue_re),
    .rdata         (div1_rsqueue_rdata),
    .read_index     (div1_rsqueue_read_index),
    .full          (div1_rsqueue_full),
    .not_ready     (div1_rsqueue_empty),
    .ready_output  (div1_rsqueue_ready_output),
    .valid_signals (div1_rsqueue_valid_outputs),
    .paddr_index   (wb_rd_paddr),  //Writeback - Needs changed
    .index_enable  (wb_rd_status) //Writeback - Needs changed
  );

  improved_reservation_queue #(
    .DEPTH(BR1_RES_Q_DEPTH),
    .WIDTH(BR1_RES_Q_WIDTH))
  br1_reservation_queue(
    .clk           (clk),
    .rst           (rst),

    .we            (br1_rsqueue_we),
    .wdata         (br1_rsqueue_wdata),
    .re            (br1_rsqueue_re),
    .read_index     (br1_rsqueue_read_index),
    .rdata         (br1_rsqueue_rdata),
    .full          (br1_rsqueue_full),
    .not_ready     (br1_rsqueue_empty),
    .ready_output  (br1_rsqueue_ready_output),
    .valid_signals (br1_rsqueue_valid_outputs),

    .paddr_index   (wb_rd_paddr),  //Writeback - Needs changed
    .index_enable  (wb_rd_status) //Writeback - Needs changed
  );

  //=========================================================================
  //        OUT_OF_ORDER ---> IN-ORDER 
  //=========================================================================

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

  writeback writeback (
    // PRF/RAT will need wb_rd paddr/data/status, reservation stations will likely need paddr (to set to ready in RS)
    .ex_wb_reg(ex_wb_reg),
    .wb_rob_index(wb_rob_index),  // Index into ROB
    .wb_rob_status(wb_rob_status),  // If high, then index into ROB and set status to rdy to commit
    .wb_rd_paddr(wb_rd_paddr), // p_addr information for wb_bus
    .wb_rd_data(wb_rd_data), // data information for wb_bus
    .wb_rd_status(wb_rd_status) // indicates that wb_bus contains valid information
  );

  // commit_rob_status output -> check head of rob to see if ready to commit
  always_comb begin
    if(commit_rob_output.status == 1'b1) begin
      commit_rob_status = 1'b1;
    end
    else begin
      commit_rob_status = 1'b0;
    end
  end

  indexing_buffer_queue #(.DEPTH(ROB_DEPTH), .WIDTH(ROB_WIDTH)) reorder_buffer(
    // Will need logic for index data depending on if changing status to "commit", setting branch taken/predicted, etc.
    .clk(clk),
    .rst(rst),
    .index(wb_rob_index),
    .index_enable(wb_rob_status),
    .index_data(27'b1 << 20),  // Make localparam based on "status" field within rob_type. Fine for CP2, may need to change based on branch mispredicts in future
    .we(rn_rob_status),
    .wdata(rn_rob_input),
    .wptr_index(rn_rob_index),
    .re(commit_rob_status), // If head of queue is ready to commit ("status" == 1)
    .rdata(commit_rob_output),
    .full(rob_rn_stall)
    // ROB full = cannot allocate, stall rename
    // ROB empty doesn't matter (probably)
  );

  commit commit(
    // Send comm_rrat values to rrat for updating
    .commit_rob_output(commit_rob_output),
    .commit_rob_status(commit_rob_status),
    .comm_rrat_valid(comm_rrat_valid),
    .comm_rrat_pdest(comm_rrat_pdest),
    .comm_rrat_rd(comm_rrat_rd),
    .rrat_fl_valid(rrat_fl_valid)
  ); 

rrat_regfile rrat(
  .clk(clk),
  .rst(rst),
  .rrat_enable(comm_rrat_valid),
  .new_paddr(comm_rrat_pdest),
  .rd(comm_rrat_rd),
  .old_paddr(rrat_fl_paddr)
  );

  free_list #(.DEPTH(NUM_PHYS_REGS - 32), .WIDTH(PADDR_WIDTH))free_list(
    .clk(clk),
    .rst(rst),
    .we(rrat_fl_valid),
    .wdata(rrat_fl_paddr),
    .re(fl_rn_valid),
    .rdata(fl_rn_paddr),
    .empty(fl_rn_stall)
    // Will never be trying to push to free list when full, since every committed instruction was 
    // first allocated in rename (and thus a spot in the free list was made available)
    // If empty - rename needs to wait until commit pushes entry
  );

endmodule : cpu
