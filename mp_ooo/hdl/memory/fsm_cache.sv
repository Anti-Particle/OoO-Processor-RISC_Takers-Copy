module fsm_cache
import cache_types::*;
(
    input   logic           clk,
    input   logic           rst,

    // cpu side signals, ufp -> upward facing port
    input   logic   [31:0]  ufp_addr,
    input   logic   [3:0]   ufp_rmask,
    input   logic   [3:0]   ufp_wmask,
    output  logic   [31:0]  ufp_rdata,
    input   logic   [31:0]  ufp_wdata,
    output  logic           ufp_resp,
    output  logic   [255:0] ufp_line,
    output  logic   [31:0]  ufp_addr_latch,

    // memory side signals, dfp -> downward facing port
    output  logic   [31:0]  dfp_addr,
    output  logic           dfp_read,
    output  logic           dfp_write,
    input   logic   [255:0] dfp_rdata,
    output  logic   [255:0] dfp_wdata,
    input   logic           dfp_resp,
    input   logic           dfp_ready,

    output  logic           dfp_requesting,
    output  logic           is_holding,
    output  logic           started_holding
);

    cache_state fsm_current, fsm_next;

    logic is_memory_access;
    assign is_memory_access = ufp_rmask != '0 || ufp_wmask != '0;

    logic is_write_request;
    assign is_write_request = ufp_wmask != '0;

    // logic [31:0]  ufp_addr_latch;
    logic [3:0]   ufp_rmask_latch;
    logic [3:0]   ufp_wmask_latch;
    logic [31:0]  ufp_wdata_latch;

    logic start_holding;

    logic latched_write_request;
    assign latched_write_request = ufp_wmask_latch != '0;
    assign start_holding = (fsm_current == idle) && is_memory_access && !is_holding;

    always_ff @(posedge clk) begin
      if(rst)
        is_holding <= 1'b0;
      else if(start_holding)
        is_holding <= 1'b1;
      else if (fsm_current == hit && ufp_resp)
        is_holding <= 1'b0;
      // else if(ufp_rmask_latch != 0 && ufp_rmask == 0 && fsm_current == prealloc) 
      //   is_holding <= 1'b0;
    end

    always_ff @(posedge clk) begin
      if(rst) begin
        ufp_addr_latch  <= '0;
        ufp_rmask_latch <= '0;
        ufp_wmask_latch <= '0;
        ufp_wdata_latch <= '0;
      end
      else if(start_holding) begin
        ufp_addr_latch  <= ufp_addr;
        ufp_rmask_latch <= ufp_rmask;
        ufp_wmask_latch <= ufp_wmask;
        ufp_wdata_latch <= ufp_wdata;
      end
    end

    logic chip_select  [4]; //active low, use !mem_access

    logic we_data  [4];
    logic we_tag   [4];
    logic we_valid [4];
    logic we_dirty [4];

    logic [31:9] addr_tag;
    logic [8:5]  addr_index;
    logic [4:0]  addr_offset;
    assign addr_tag   = ufp_addr_latch[31:9];
    assign addr_index = ufp_addr_latch[8:5];
    assign addr_offset = ufp_addr_latch[4:0];

    logic [8:5] addr_index_comb;
    assign addr_index_comb = ufp_addr[8:5];

    logic [8:5] correct_addr_index;
    assign correct_addr_index = is_holding ? addr_index : addr_index_comb;

    logic [255:0] rdata_arrays  [4]; //wires
    logic [31:9]  rtag_arrays   [4]; //wires
    logic         rvalid_arrays [4]; //wires
    logic         rdirty_arrays [4];

    logic [255:0] wdata_arrays  [4];
    logic [31:9]  wtag_arrays   [4]; 

    logic [31:0]  wmask_arrays  [4];

    logic         wvalid_arrays [4];
    logic         wdirty_arrays [4];

    logic         lru_cs;
    logic         lru_we;
    logic [2:0]   lru_rdata;
    logic [2:0]   lru_wdata;


    logic [1:0]   coldest_way;

    logic         is_hit;
    logic [1:0]   hit_index;

    logic [3:0]   hit_array;

    generate for (genvar i = 0; i < 4; i++) begin : arrays
        fsm_cache_data_array data_array (
            .clk0       (clk),
            .csb0       (chip_select[i]),
            .web0       (we_data[i]),
            .wmask0     (wmask_arrays[i]),
            .addr0      (correct_addr_index),
            .din0       (wdata_arrays[i]),
            .dout0      (rdata_arrays[i])
        );
        fsm_cache_tag_array tag_array (
            .clk0       (clk),
            .csb0       (chip_select[i]),
            .web0       (we_tag[i]),
            .addr0      (correct_addr_index),
            .din0       (wtag_arrays[i]),
            .dout0      (rtag_arrays[i])
        );
        sp_ff_array valid_array (
            .clk0       (clk),
            .rst0       (rst),
            .csb0       (chip_select[i]),
            .web0       (we_valid[i]),
            .addr0      (correct_addr_index),
            .din0       (wvalid_arrays[i]),
            .dout0      (rvalid_arrays[i])
        );
        sp_ff_array dirty_array (
            .clk0       (clk),
            .rst0       (rst),
            .csb0       (chip_select[i]),
            .web0       (we_dirty[i]),
            .addr0      (correct_addr_index),
            .din0       (wdirty_arrays[i]),
            .dout0      (rdirty_arrays[i])
        );
    end endgenerate

    sp_ff_array #(          // X1:X2:X3, X1 = X2 or X3, X2 = 1 or 2, X3 = 3 or 4
        .WIDTH      (3)
    ) lru_array (
        .clk0       (clk),
        .rst0       (rst),
        .csb0       (lru_cs),
        .web0       (lru_we),
        .addr0      (correct_addr_index),
        .din0       (lru_wdata),
        .dout0      (lru_rdata)
    );

    always_ff @(posedge clk) begin
        if(rst)
          fsm_current <= idle;
        else
          fsm_current <= fsm_next;
    end

    always_comb begin
      unique casez(lru_rdata)
        3'b?11:
          coldest_way = 2'd0;
        3'b?01:
          coldest_way = 2'd1;
        3'b1?0:
          coldest_way = 2'd2;
        3'b0?0:
          coldest_way = 2'd3;
        default:
          coldest_way = 2'd0; 
      endcase
    end

    always_comb begin

      is_hit = '0;
      hit_array = '0;

      for(integer i = 0; i < 4; i++) begin
        hit_array[i] = rvalid_arrays[i] && (rtag_arrays[i] == addr_tag);
      end

      is_hit = |hit_array;

      priority casez(hit_array)
        4'b???1:
          hit_index = 2'd0;
        4'b??1?:
          hit_index = 2'd1;
        4'b?1??:
          hit_index = 2'd2;
        4'b1???:
          hit_index = 2'd3;
        default:
          hit_index = 2'd0;
      endcase
    end

    always_ff @(posedge clk) begin
      if(rst || ufp_resp || started_holding)
        started_holding <= 1'b0;
      else if(start_holding)
        started_holding <= 1'b1;
    end


    always_comb begin

      fsm_next = fsm_current;

      for(integer i = 0; i < 4; i++) begin
        chip_select[i]  = 1'b0; //True

        we_data  [i] = 1'b1;
        we_tag   [i] = 1'b1;
        we_valid [i] = 1'b1;
        we_dirty [i] = 1'b1;

        we_dirty[i] = 1'b1;

        wdata_arrays[i]  = rdata_arrays[i];
        wtag_arrays[i]   = '0;
        wmask_arrays[i]  = '0;
        wvalid_arrays[i] = '0;
        wdirty_arrays[i] = '0;
      end

      ufp_rdata = '0;
      ufp_line  = '0;
      ufp_resp  = 1'b0;

      dfp_addr = '0;
      dfp_read = 1'b0;
      dfp_write = 1'b0;
      dfp_wdata = '0;

      dfp_requesting = 1'b0;

      lru_cs = 1'b0;  //True
      lru_we = 1'b1;
      lru_wdata = '0;


      unique case (fsm_current)
        idle: begin
          if(is_memory_access) begin
            fsm_next = hit;
          end
          else begin
            fsm_next = idle;
          end
        end
        hit: begin
          if(!latched_write_request) begin
            if(is_hit) begin
              ufp_rdata = rdata_arrays[hit_index][(addr_offset * 8) +: 32] & {{8{ufp_rmask_latch[3]}}, {8{ufp_rmask_latch[2]}}, {8{ufp_rmask_latch[1]}}, {8{ufp_rmask_latch[0]}}};
              ufp_line  = rdata_arrays[hit_index];

              ufp_resp  = 1'b1;

              lru_we = 1'b0; //Enable
              lru_wdata[0] = hit_index > 2'd1  ? 1'b1 : 1'b0;
              lru_wdata[1] = hit_index <= 2'd1 ? (hit_index == 2'd1 ? 1'b1 : 1'b0) : lru_rdata[1];
              lru_wdata[2] = hit_index > 2'd1  ? (hit_index == 2'd3 ? 1'b1 : 1'b0) : lru_rdata[2]; 
                
              fsm_next = idle;
            end
            else begin
              if(rdirty_arrays[coldest_way])
                fsm_next = prewrite;
              else
                fsm_next = prealloc;
            end
          end
          else if(latched_write_request) begin
            if(is_hit) begin
              case(addr_offset[4:2])    

                3'b000: begin
                  if(ufp_wmask_latch[0] == 1'b1)
                    wdata_arrays[hit_index][7:0] = ufp_wdata_latch[7:0];
                  if(ufp_wmask_latch[1] == 1'b1)
                    wdata_arrays[hit_index][15:8] = ufp_wdata_latch[15:8];
                  if(ufp_wmask_latch[2] == 1'b1)
                    wdata_arrays[hit_index][23:16] = ufp_wdata_latch[23:16];
                  if(ufp_wmask_latch[3] == 1'b1)
                    wdata_arrays[hit_index][31:24] = ufp_wdata_latch[31:24];

                  wmask_arrays[hit_index] = {{28{1'b0}}, ufp_wmask_latch};
                end
                3'b001: begin
                  if(ufp_wmask_latch[0] == 1'b1)
                    wdata_arrays[hit_index][39:32] = ufp_wdata_latch[7:0];
                  if(ufp_wmask_latch[1] == 1'b1)
                    wdata_arrays[hit_index][47:40] = ufp_wdata_latch[15:8];
                  if(ufp_wmask_latch[2] == 1'b1)
                    wdata_arrays[hit_index][55:48] = ufp_wdata_latch[23:16];
                  if(ufp_wmask_latch[3] == 1'b1)
                    wdata_arrays[hit_index][63:56] = ufp_wdata_latch[31:24];

                  wmask_arrays[hit_index] = {{24{1'b0}}, ufp_wmask_latch, {4{1'b0}}};
                end
                3'b010: begin
                  if(ufp_wmask_latch[0] == 1'b1)
                    wdata_arrays[hit_index][71:64] = ufp_wdata_latch[7:0];
                  if(ufp_wmask_latch[1] == 1'b1)
                    wdata_arrays[hit_index][79:72] = ufp_wdata_latch[15:8];
                  if(ufp_wmask_latch[2] == 1'b1)
                    wdata_arrays[hit_index][87:80] = ufp_wdata_latch[23:16];
                  if(ufp_wmask_latch[3] == 1'b1)
                    wdata_arrays[hit_index][95:88] = ufp_wdata_latch[31:24];

                  wmask_arrays[hit_index] = {{20{1'b0}}, ufp_wmask_latch, {8{1'b0}}};
                end
                3'b011: begin
                  if(ufp_wmask_latch[0] == 1'b1)
                    wdata_arrays[hit_index][103:96] = ufp_wdata_latch[7:0];
                  if(ufp_wmask_latch[1] == 1'b1)
                    wdata_arrays[hit_index][111:104] = ufp_wdata_latch[15:8];
                  if(ufp_wmask_latch[2] == 1'b1)
                    wdata_arrays[hit_index][119:112] = ufp_wdata_latch[23:16];
                  if(ufp_wmask_latch[3] == 1'b1)
                    wdata_arrays[hit_index][127:120] = ufp_wdata_latch[31:24];
                    
                  wmask_arrays[hit_index] = {{16{1'b0}}, ufp_wmask_latch, {12{1'b0}}};
                end
                3'b100: begin
                  if(ufp_wmask_latch[0] == 1'b1)
                    wdata_arrays[hit_index][135:128] = ufp_wdata_latch[7:0];
                  if(ufp_wmask_latch[1] == 1'b1)
                    wdata_arrays[hit_index][143:136] = ufp_wdata_latch[15:8];
                  if(ufp_wmask_latch[2] == 1'b1)
                    wdata_arrays[hit_index][151:144] = ufp_wdata_latch[23:16];
                  if(ufp_wmask_latch[3] == 1'b1)
                    wdata_arrays[hit_index][159:152] = ufp_wdata_latch[31:24];

                  wmask_arrays[hit_index] = {{12{1'b0}}, ufp_wmask_latch, {16{1'b0}}};
                end
                3'b101: begin
                  if(ufp_wmask_latch[0] == 1'b1)
                    wdata_arrays[hit_index][167:160] = ufp_wdata_latch[7:0];
                  if(ufp_wmask_latch[1] == 1'b1)
                    wdata_arrays[hit_index][175:168] = ufp_wdata_latch[15:8];
                  if(ufp_wmask_latch[2] == 1'b1)
                    wdata_arrays[hit_index][183:176] = ufp_wdata_latch[23:16];
                  if(ufp_wmask_latch[3] == 1'b1)
                    wdata_arrays[hit_index][191:184] = ufp_wdata_latch[31:24];

                  wmask_arrays[hit_index] = {{8{1'b0}}, ufp_wmask_latch, {20{1'b0}}};
                end
                3'b110: begin
                  if(ufp_wmask_latch[0] == 1'b1)
                    wdata_arrays[hit_index][199:192] = ufp_wdata_latch[7:0];
                  if(ufp_wmask_latch[1] == 1'b1)
                    wdata_arrays[hit_index][207:200] = ufp_wdata_latch[15:8];
                  if(ufp_wmask_latch[2] == 1'b1)
                    wdata_arrays[hit_index][215:208] = ufp_wdata_latch[23:16];
                  if(ufp_wmask_latch[3] == 1'b1)
                    wdata_arrays[hit_index][223:216] = ufp_wdata_latch[31:24];

                  wmask_arrays[hit_index] = {{4{1'b0}}, ufp_wmask_latch, {24{1'b0}}};
                end
                3'b111: begin
                  if(ufp_wmask_latch[0] == 1'b1)
                    wdata_arrays[hit_index][231:224] = ufp_wdata_latch[7:0];
                  if(ufp_wmask_latch[1] == 1'b1)
                    wdata_arrays[hit_index][239:232] = ufp_wdata_latch[15:8];
                  if(ufp_wmask_latch[2] == 1'b1)
                    wdata_arrays[hit_index][247:240] = ufp_wdata_latch[23:16];
                  if(ufp_wmask_latch[3] == 1'b1)
                    wdata_arrays[hit_index][255:248] = ufp_wdata_latch[31:24];

                  wmask_arrays[hit_index] = {ufp_wmask_latch, {28{1'b0}}}; 
                end
              endcase

              ufp_resp  = 1'b1;
              we_data[hit_index] = 1'b0;
              we_dirty[hit_index] = 1'b0;
              we_valid[hit_index] = 1'b0;

              wdirty_arrays[hit_index] = 1'b1;
              wvalid_arrays[hit_index] = 1'b1;

              lru_cs = 1'b0;
              lru_we = 1'b0; //Enable
              lru_wdata[0] = hit_index > 2'd1  ? 1'b1 : 1'b0;
              lru_wdata[1] = hit_index <= 2'd1 ? (hit_index == 2'd1 ? 1'b1 : 1'b0) : lru_rdata[1];
              lru_wdata[2] = hit_index > 2'd1  ? (hit_index == 2'd3 ? 1'b1 : 1'b0) : lru_rdata[2]; 
                
              fsm_next = idle;
            end
            else begin
              if(rdirty_arrays[coldest_way])
                fsm_next = prewrite;
              else
                fsm_next = prealloc;
            end
          end
        end
        prewrite: begin
          dfp_requesting = 1'b1;
          if(!dfp_ready)
            fsm_next = prewrite;
          else begin
            dfp_addr[31:9] = rtag_arrays[coldest_way][31:9];
            dfp_addr[8:5]  = addr_index;
            dfp_addr[4:0]  = '0;

            dfp_wdata = rdata_arrays[coldest_way];
            dfp_write = 1'b1;

            fsm_next = writeback;
          end
        end
        writeback: begin
          dfp_requesting = 1'b1;
          dfp_addr[31:9] = rtag_arrays[coldest_way][31:9];
          dfp_addr[8:5]  = addr_index;
          dfp_addr[4:0]  = '0;

          dfp_wdata = rdata_arrays[coldest_way];
          dfp_write = 1'b1;

          we_dirty[coldest_way] = 1'b0;
          wdirty_arrays[coldest_way] = 1'b0;

          if(!dfp_resp)
            fsm_next = writeback;
          else
            fsm_next = prealloc;
        end
        prealloc: begin
          dfp_requesting = 1'b1;
          if(!dfp_ready)
            fsm_next = prealloc;
          else begin
            dfp_addr[31:5] = ufp_addr_latch[31:5];
            dfp_addr[4:0] = '0;
            dfp_read = 1'b1;

            fsm_next = allocate;
          end
        end
        allocate: begin
          //dfp_requesting = 1'b1;
          lru_cs = 1'b0;
          lru_we = 1'b1; //False

          chip_select[coldest_way]   = 1'b0; 

          dfp_addr[31:5] = ufp_addr_latch[31:5];
          dfp_addr[4:0] = '0;
          //dfp_read = 1'b1;

          wvalid_arrays[coldest_way] = 1'b1;
          we_valid[coldest_way] = 1'b0;

          wtag_arrays[coldest_way]   = addr_tag;
          we_tag[coldest_way] = 1'b0;

          if(!dfp_resp)
            fsm_next = allocate;
          else begin
            wmask_arrays[coldest_way] = '1;
            wdata_arrays[coldest_way]  = dfp_rdata;
            we_data[coldest_way] = 1'b0;
            fsm_next = idle;
          end
        end
        default: begin
        end
      endcase
    end

endmodule : fsm_cache
