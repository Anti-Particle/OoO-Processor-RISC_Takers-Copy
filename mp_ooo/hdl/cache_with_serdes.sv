module cache_with_serdes(
  input   logic           clk,
  input   logic           rst,

  // instruction cpu side signals
  input   logic   [31:0]  inst_addr,
  input   logic   [3:0]   inst_rmask,
  input   logic   [3:0]   inst_wmask,
  output  logic   [31:0]  inst_rdata,
  input   logic   [31:0]  inst_wdata,
  output  logic           inst_resp,
  output  logic   [255:0] inst_line,
  output  logic   [31:0]  inst_addr_latch,

  // data cpu side signals
  input   logic   [31:0]  data_addr,
  input   logic   [3:0]   data_rmask,
  input   logic   [3:0]   data_wmask,
  output  logic   [31:0]  data_rdata,
  input   logic   [31:0]  data_wdata,
  output  logic           data_resp,
  output  logic   [255:0] data_line,

  // dram side signals
  output  logic   [31:0]  bmem_addr,
  output  logic           bmem_read,
  output  logic           bmem_write,
  output  logic   [63:0]  bmem_wdata,
  input   logic           bmem_ready,

  input   logic   [31:0]  bmem_raddr,
  input   logic   [63:0]  bmem_rdata,
  input   logic           bmem_rvalid,
  input   logic           comm_branch_taken
);

  logic   [31:0]      dfp_addr;
  logic               dfp_read;
  logic               dfp_write;
  logic   [255:0]     dfp_rdata;
  logic   [255:0]     dfp_wdata;
  logic               dfp_resp;
  logic               dfp_ready;

  logic   [31:0]      idfp_addr;
  logic               idfp_read;
  logic               idfp_write;
  logic   [255:0]     idfp_rdata;
  logic   [255:0]     idfp_wdata;
  logic               idfp_resp;
  logic               idfp_ready;

  logic   [31:0]      ddfp_addr;
  logic               ddfp_read;
  logic               ddfp_write;
  logic   [255:0]     ddfp_rdata;
  logic   [255:0]     ddfp_wdata;
  logic               ddfp_resp;
  logic               ddfp_ready;

  enum logic {INST, DATA} state, next_state;
  logic occupied, next_occupied;

  always_ff @(posedge clk) begin
    if (rst || comm_branch_taken) begin
      state <= INST;
      occupied <= 1'b0;
    end
    else begin
      state <= next_state;
      occupied <= next_occupied;
    end
  end

  always_comb begin
    next_state = state;
    idfp_ready = 1'b0;
    ddfp_ready = 1'b0;
    next_occupied = occupied;
    case(state)
      INST  : begin
        idfp_ready = 1'b1;
        if (~occupied) begin
          if (data_rmask != 4'b0 || data_wmask != 4'b0) begin
            next_occupied = 1'b1;
            next_state = DATA;
            idfp_ready = 1'b0;
            ddfp_ready = 1'b1;
          end
          else if (inst_rmask != 4'b0 || inst_wmask != 4'b0) begin
            next_occupied = 1'b1;
          end

        end
        if (occupied) begin
          if (dfp_resp) begin
            next_occupied = 1'b0;
          end
        end
      end
      DATA  : begin
        ddfp_ready = 1'b1;
        if(comm_branch_taken) begin
          next_state = INST;
        end
        else begin
          if (~occupied) begin
            if (inst_rmask != 4'b0 || inst_wmask != 4'b0) begin
              next_occupied = 1'b1;
              next_state = INST;
              ddfp_ready = 1'b0;
              idfp_ready = 1'b1;
            end
            else if (data_rmask != 4'b0 || data_wmask != 4'b0) begin
              next_occupied = 1'b1;
            end
          end
          if (occupied) begin
            if (dfp_resp) begin
              next_occupied = 1'b0;
            end
          end
        end
        end
        default : begin
        end
      endcase
  end

  always_comb begin
    dfp_addr  = 'x;
    dfp_read  = 1'bx;
    dfp_write = 1'bx;
    dfp_wdata = 'x;

    if(state == INST && next_state == DATA) begin
      dfp_addr  = ddfp_addr;
      dfp_read  = ddfp_read;
      dfp_write = ddfp_write;
      dfp_wdata = ddfp_wdata;
    end
    else if(state == DATA && next_state == INST) begin
      dfp_addr  = idfp_addr;
      dfp_read  = idfp_read;
      dfp_write = idfp_write;
      dfp_wdata = idfp_wdata;
    end
    else if(state == DATA && next_state == DATA) begin
      dfp_addr  = ddfp_addr;
      dfp_read  = ddfp_read;
      dfp_write = ddfp_write;
      dfp_wdata = ddfp_wdata;
    end
    else if(state == INST && next_state == INST) begin
      dfp_addr  = idfp_addr;
      dfp_read  = idfp_read;
      dfp_write = idfp_write;
      dfp_wdata = idfp_wdata;
    end

  end

  // assign dfp_addr = (state == INST || (state == DATA && next_state == INST)) ? idfp_addr : ddfp_addr;
  // assign dfp_read = (state == INST || (state == DATA && next_state == INST)) ? idfp_read : ddfp_read;
  // assign dfp_write = (state == INST || (state == DATA && next_state == INST)) ? idfp_write : ddfp_write;
  // assign dfp_wdata = (state == INST || (state == DATA && next_state == INST)) ? idfp_wdata : ddfp_wdata;


  // assign dfp_rdata = (state == INST) ? idfp_rdata : ddfp_rdata;
  // assign dfp_resp = (state == INST) ? idfp_resp : ddfp_resp;

  fsm_cache   inst_cache (
    .clk(clk),
    .rst(rst),

    .ufp_addr(inst_addr),
    .ufp_rmask(inst_rmask),
    .ufp_wmask(inst_wmask),
    .ufp_rdata(inst_rdata),
    .ufp_wdata(inst_wdata),
    .ufp_resp(inst_resp),
    .ufp_line(inst_line),
    .ufp_addr_latch(inst_addr_latch),

    .dfp_addr(idfp_addr),
    .dfp_read(idfp_read),
    .dfp_write(idfp_write),
    .dfp_rdata(dfp_rdata),
    .dfp_wdata(idfp_wdata),
    .dfp_resp(dfp_resp),
    .dfp_ready(idfp_ready & dfp_ready)
  );
  fsm_cache   data_cache (
    .clk(clk),
    .rst(rst),

    .ufp_addr(data_addr),
    .ufp_rmask(data_rmask),
    .ufp_wmask(data_wmask),
    .ufp_rdata(data_rdata),
    .ufp_wdata(data_wdata),
    .ufp_resp(data_resp),
    .ufp_line(data_line),

    .dfp_addr(ddfp_addr),
    .dfp_read(ddfp_read),
    .dfp_write(ddfp_write),
    .dfp_rdata(dfp_rdata),
    .dfp_wdata(ddfp_wdata),
    .dfp_resp(dfp_resp),
    .dfp_ready(ddfp_ready & dfp_ready)
  );
  dram_serdes serdes(
    .*
  );
endmodule