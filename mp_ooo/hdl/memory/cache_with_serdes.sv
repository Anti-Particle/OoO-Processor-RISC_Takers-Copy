module cache_with_serdes
import bram_types::*;
(
  input   logic           clk,
  input   logic           rst,

  // instruction cpu side signals
  input   logic   [31:0]  inst_addr,
  input   logic           inst_read,
  output  logic           inst_resp,
  output  logic   [255:0] inst_line,
  //output  logic   [31:0]  inst_rdata,
  output  logic   [31:0]  inst_addr_latch,
  output  logic           icache_ready,
  input   logic           cache_mem_stall,

  input   logic   [31:0]  pc,

  // data cpu side signals
  input   logic   [31:0]  dmem_addr,
  input   logic   [3:0]   dmem_rmask,
  input   logic   [3:0]   dmem_wmask,
  output  logic   [31:0]  dmem_rdata,
  input   logic   [31:0]  dmem_wdata,
  output  logic           dmem_resp,
  output  logic   [255:0] data_line,
  output  logic   [31:0]  dmem_raddr,

  output  logic           dcache_is_holding,
  output  logic           dcache_started_holding,

  // dram side signals
  output  logic   [31:0]  bmem_addr,
  output  logic           bmem_read,
  output  logic           bmem_write,
  output  logic   [63:0]  bmem_wdata,
  input   logic           bmem_ready,

  input   logic   [31:0]  bmem_raddr,
  input   logic   [63:0]  bmem_rdata,
  input   logic           bmem_rvalid,

  input   logic           branch_mispredict
);
  logic   [31:0]      idfp_addr;
  logic               idfp_read;
  logic               idfp_write;
  logic   [255:0]     idfp_rdata;
  logic   [255:0]     idfp_wdata;
  logic               idfp_resp;
  logic               idfp_ready;
  logic               idfp_requesting;

  logic               idfp_ack;
  logic   [31:0]      idfp_raddr;
  logic               icache_error;

  logic   [31:0]      ddfp_addr;
  logic               ddfp_read;
  logic               ddfp_write;
  logic   [255:0]     ddfp_rdata;
  logic   [255:0]     ddfp_wdata;
  logic               ddfp_resp;
  logic               ddfp_ready;
  logic               ddfp_requesting;

  assign idfp_write = '0;
  assign idfp_wdata = '0;

  assign idfp_ack = 1'b1;

  bram_type_t cache_priority;

  serdes_write_state write_state;
  logic just_finished_write;

  logic [255:0] bmem_rdata_latch;
  logic [31:0]  bmem_raddr_latch;
  logic         bmem_rvalid_latch;

  serdes_read_state read_state; 

  logic bqueue_push;
  logic bqueue_pop;
  bqueue_entry_t bqeueue_wdata;
  bqueue_entry_t bqeueue_rdata;
  logic bqueue_full;
  logic bqueue_not_ready;

  logic is_itrans_in_queue;
  bram_type_t is_itrans_type;
  

  arbiter_queue ooo_addr_queue(
    .clk       (clk), 
    .rst       (rst),
    
    .we0       (bqueue_push),
    .re        (bqueue_pop),
    .wdata0    (bqeueue_wdata),
    .re0_addr  (bmem_raddr_latch),     // Length tbd
    .rdata     (bqeueue_rdata),
    
    .full      (bqueue_full),
    .empty     (),
    .not_ready (bqueue_not_ready),
    
    .branch_mispredict(1'b0),

    .in_queue(is_itrans_in_queue),
    .in_queue_transaction(is_itrans_type),

    .req_1_addr(idfp_addr)
  );

  always_ff @(posedge clk) begin
    if(rst)
      read_state <= serdes_read0;
    else if(bmem_rvalid) begin
      case(read_state)
        serdes_read0:
          read_state <= serdes_read1;
        serdes_read1:
          read_state <= serdes_read2;
        serdes_read2:
          read_state <= serdes_read3;
        serdes_read3:
          read_state <= serdes_read0;
      endcase
    end
  end

  always_ff @(posedge clk) begin
    if(rst) begin
      bmem_rdata_latch <= '0;
      bmem_raddr_latch <= '0;
    end
    else if(bmem_rvalid) begin
      if(read_state == serdes_read0)
        bmem_rdata_latch[63:0] <= bmem_rdata;
      else if(read_state == serdes_read1) begin
        bmem_rdata_latch[127:64] <= bmem_rdata;
        bmem_raddr_latch <= bmem_raddr;
      end
      else if(read_state == serdes_read2)
        bmem_rdata_latch[191:128] <= bmem_rdata;
      else if(read_state == serdes_read3)
        bmem_rdata_latch[255:192] <= bmem_rdata;
    end
  end

  always_ff @(posedge clk) begin
    if(rst)
      bmem_rvalid_latch <= 1'b0;
    else if(bmem_rvalid && read_state == serdes_read3)
      bmem_rvalid_latch <= 1'b1;
    else
      bmem_rvalid_latch <= 1'b0;
  end

  always_comb begin
    bqueue_push = 1'b0;
    bqeueue_wdata = '0;
    bqeueue_wdata.bmem_trans_type = type_inv;

    if(idfp_read && !bqueue_full) begin
      bqueue_push = 1'b1;
      bqeueue_wdata.valid = 1'b1;
      bqeueue_wdata.bmem_trans_type = type_inst;
      bqeueue_wdata.addr = idfp_addr;
    end
    else if(ddfp_read && !bqueue_full) begin
      bqueue_push = 1'b1;
      bqeueue_wdata.valid = 1'b1;
      bqeueue_wdata.bmem_trans_type = type_data;
      bqeueue_wdata.addr = ddfp_addr;
    end
  end

  always_comb begin
    ddfp_resp = 1'b0;
    ddfp_rdata = '0;

    if(bmem_rvalid_latch && !bqueue_not_ready && bqeueue_rdata.bmem_trans_type == type_data) begin
      ddfp_resp = 1'b1;
      ddfp_rdata = bmem_rdata_latch;
    end
    else if(write_state == serdes_write3)
      ddfp_resp = 1'b1;
  end

  always_comb begin
    idfp_resp = 1'b0;
    idfp_rdata = '0;

    if(bmem_rvalid_latch && !bqueue_not_ready && bqeueue_rdata.bmem_trans_type == type_inst) begin
      idfp_resp = 1'b1;
      idfp_rdata = bmem_rdata_latch;
    end
  end

  assign bqueue_pop = bmem_rvalid_latch;


  always_ff @(posedge clk) begin
    if(rst)
      write_state <= serdes_write0;
    else if (bmem_ready && ddfp_write) begin
      case(write_state)
        serdes_write0:
          write_state <= serdes_write1;
        serdes_write1:
          write_state <= serdes_write2;
        serdes_write2:
          write_state <= serdes_write3;
        serdes_write3:
          write_state <= serdes_write0;
      endcase
    end
  end

  always_ff @(posedge clk) begin
    if(rst)
      just_finished_write <= 1'b0;
    else if(write_state == serdes_write3)
      just_finished_write <= 1'b1;
    else if(just_finished_write)
      just_finished_write <= 1'b0;
  end

  always_comb begin
    bmem_addr  = '0;
    bmem_read  = 1'b0;
    bmem_write = 1'b0;
    bmem_wdata = '0;

    if(bmem_ready) begin
      if(ddfp_write) begin
        if(!just_finished_write) begin
          bmem_write = 1'b1;
          bmem_addr = ddfp_addr;
        end
        else
          bmem_write = 1'b0;

        case(write_state)
          serdes_write0:
            bmem_wdata = ddfp_wdata[63:0];
          serdes_write1:
            bmem_wdata = ddfp_wdata[127:64];
          serdes_write2:
            bmem_wdata = ddfp_wdata[191:128];
          serdes_write3:
            bmem_wdata = ddfp_wdata[255:192];
        endcase
      end
      else if(idfp_read && !bqueue_full && !(is_itrans_in_queue && is_itrans_type == type_inst)) begin
        bmem_addr = idfp_addr;
        bmem_read = 1'b1;
      end
      else if(ddfp_read && !bqueue_full) begin
          bmem_addr = ddfp_addr;
          bmem_read = 1'b1;
      end
    end
  end

  always_comb begin
    idfp_ready = 1'b1;
    ddfp_ready = 1'b1;

    if(bqueue_full) begin
      idfp_ready = 1'b0;
      ddfp_ready = 1'b0;
    end
    if(idfp_requesting && !ddfp_requesting && !bqueue_full) begin
      idfp_ready = 1'b1;
      ddfp_ready = 1'b0;
    end
    else if(ddfp_requesting && !idfp_requesting && !bqueue_full) begin
      idfp_ready = 1'b0;
      ddfp_ready = 1'b1;
    end
    if(cache_priority == type_inst && idfp_requesting && ddfp_requesting && !bqueue_full) begin
      idfp_ready = 1'b1;
      ddfp_ready = 1'b0;
    end
    else if(cache_priority == type_data && ddfp_requesting && idfp_requesting && !bqueue_full) begin
      idfp_ready = 1'b0;
      ddfp_ready = 1'b1;
    end
  end

  // always_ff @(posedge clk) begin
  //   if(rst) begin
  //     idfp_ready <= 1'b0;
  //     ddfp_ready <= 1'b0;
  //   end
  //   if(idfp_requesting && !ddfp_requesting && !bqueue_full) begin
  //     idfp_ready <= 1'b1;
  //     ddfp_ready <= 1'b0;
  //   end
  //   else if(ddfp_requesting && !idfp_requesting && !bqueue_full) begin
  //     idfp_ready <= 1'b0;
  //     ddfp_ready <= 1'b1;
  //   end
  //   if(cache_priority == type_inst && idfp_requesting && ddfp_requesting && !bqueue_full) begin
  //     idfp_ready <= 1'b1;
  //     ddfp_ready <= 1'b0;
  //   end
  //   else if(cache_priority == type_data && ddfp_requesting && idfp_requesting && !bqueue_full) begin
  //     idfp_ready <= 1'b0;
  //     ddfp_ready <= 1'b1;
  //   end
  //   else begin
  //     idfp_ready <= 1'b1;
  //     ddfp_ready <= 1'b1;
  //   end
  // end

  always_ff @(posedge clk) begin
    if(rst)
      cache_priority <= type_inst;
    else if(idfp_resp || ddfp_resp) begin
      if(cache_priority == type_inst)
        cache_priority <= type_data;
      else
        cache_priority <= type_inst;
    end
  end


  icache_pipe_ooo inst_cache (
    .clk       (clk),
    .rst       (rst),

    .ufp_addr  (inst_addr),
    .ufp_read  (inst_read),
    .ufp_line  (inst_line),
    //.ufp_rdata (inst_rdata),
    .ufp_resp  (inst_resp),
    .ufp_raddr (inst_addr_latch),
    .ufp_ready (icache_ready),
    .bqueue_full(bqueue_full),
    .is_itrans_in_queue(is_itrans_in_queue),
    .is_itrans_type(is_itrans_type),

    .cache_mem_stall(cache_mem_stall),

    .pc_monitor(pc),
    .branch_mispredict(branch_mispredict),

    .dfp_addr  (idfp_addr),
    .dfp_read  (idfp_read),
    .dfp_rdata (idfp_rdata),
    .dfp_resp  (idfp_resp),
    .dfp_raddr (bmem_raddr_latch),
    //.dfp_raddr (hold_idfp_addr),
    .dfp_ready (idfp_ready),
    .dfp_ack   (idfp_ack),
    
    .dfp_requesting (idfp_requesting),

    .error (icache_error)
  );

  fsm_cache   data_cache (
    .clk(clk),
    .rst(rst),

    .ufp_addr(dmem_addr),
    .ufp_rmask(dmem_rmask),
    .ufp_wmask(dmem_wmask),
    .ufp_rdata(dmem_rdata),
    .ufp_wdata(dmem_wdata),
    .ufp_resp(dmem_resp),
    .ufp_line(data_line),
    .ufp_addr_latch(dmem_raddr),

    .dfp_addr(ddfp_addr),
    .dfp_read(ddfp_read),
    .dfp_write(ddfp_write),
    .dfp_rdata(ddfp_rdata),
    .dfp_wdata(ddfp_wdata),
    .dfp_resp(ddfp_resp),
    .dfp_ready(ddfp_ready),
    .dfp_requesting(ddfp_requesting),
    .is_holding(dcache_is_holding),
    .started_holding(dcache_started_holding)
  );
  // dram_serdes serdes(
  //   .*
  // );
endmodule
