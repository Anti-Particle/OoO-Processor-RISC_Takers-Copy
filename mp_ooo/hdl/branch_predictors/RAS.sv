module RAS
#(
  parameter DEPTH = 16,
  parameter ADDR_WIDTH = $clog2(DEPTH)
)
(
  input  logic        clk,
  input  logic        rst,

  input  logic        spec_push,
  input  logic [31:0] spec_push_addr,

  input  logic        spec_pop,
  output logic [31:0] spec_pop_addr,

  input  logic        arch_push,
  // input  logic [31:0] arch_push_addr,

  input  logic        arch_pop,

  input  logic        ras_mispredict,

  output logic        spec_empty,
  output logic        spec_full,

  output logic        arch_empty,
  output logic        arch_full
);

  logic [31:0]         spec_stack [DEPTH];
  logic [ADDR_WIDTH:0] spec_ptr;

  // logic [31:0]         arch_stack [DEPTH];
  logic [ADDR_WIDTH:0] arch_ptr;

  assign spec_empty = spec_ptr == '0;
  assign spec_full  = spec_ptr[ADDR_WIDTH];

  assign arch_empty = arch_ptr == '0;
  assign arch_full  = arch_ptr[ADDR_WIDTH];

  always_comb begin
    if(spec_empty)
      spec_pop_addr = 'x;
    else
      spec_pop_addr = spec_stack[spec_ptr - 1];
  end

  logic [ADDR_WIDTH:0] spec_ptr_next, arch_ptr_next;

  always_comb begin
    spec_ptr_next = spec_ptr;
    arch_ptr_next = arch_ptr;

    if(spec_push && !spec_full && !spec_pop)
      spec_ptr_next = spec_ptr + ADDR_WIDTH'(1);
    else if(spec_pop && !spec_empty && !spec_push)
      spec_ptr_next = spec_ptr - ADDR_WIDTH'(1);
    else if(spec_push && spec_pop && !spec_empty)
      spec_ptr_next = spec_ptr; //+1-1

    if(arch_push && !arch_full && !arch_pop)
      arch_ptr_next = arch_ptr + ADDR_WIDTH'(1);
    else if(arch_pop && !arch_empty && !arch_push)
      arch_ptr_next = arch_ptr - ADDR_WIDTH'(1);
    else if(arch_push && arch_pop && !arch_empty)
      arch_ptr_next = arch_ptr; //+1-1
  end

  always_ff @(posedge clk) begin
    if(rst) begin
      spec_ptr <= '0;
      arch_ptr <= '0;

      for(integer unsigned i = 0; i < DEPTH; i++) begin
        spec_stack[i] <= '0;
        // arch_stack[i] <= '0;
      end
    end
    else begin
      if(ras_mispredict) begin
        spec_ptr <= arch_ptr_next;
        arch_ptr <= arch_ptr_next;

        // for(integer unsigned i = 0; i < DEPTH; i++)
        //   spec_stack[i] <= arch_stack[i];

        // if(arch_push && !arch_full && !arch_pop) begin
        //   archfor(integer unsigned i = 0; i < DEPTH; i++)
        //   spec_stack[i] <= arch_stack[i];
        // spec_stack[arch_ptr[ADDR_WIDTH-1:0]] <= arch_push_addr;
        //   spec_stack[arch_ptr[ADDR_WIDTH-1:0]] <= arch_push_addr;
        // end
        // else if(arch_push && arch_pop && !arch_empty) begin
        //   arch_stack[arch_ptr[ADDR_WIDTH-1:0] - 1] <= arch_push_addr;
        //   spec_stack[arch_ptr[ADDR_WIDTH-1:0] - 1] <= arch_push_addr;
        // end
      end
      else begin
        if(spec_push && !spec_full && !spec_pop)
          spec_stack[spec_ptr[ADDR_WIDTH-1:0]] <= spec_push_addr;
        else if(spec_push && spec_pop && !spec_empty)
          spec_stack[spec_ptr[ADDR_WIDTH-1:0] - 1] <= spec_push_addr;

        // if(arch_push && !arch_full && !arch_pop)
        //   arch_stack[arch_ptr[ADDR_WIDTH-1:0]] <= arch_push_addr;
        // else if(arch_push && arch_pop && !arch_empty)
        //   arch_stack[arch_ptr[ADDR_WIDTH-1:0] - 1] <= arch_push_addr;

        spec_ptr <= spec_ptr_next;
        arch_ptr <= arch_ptr_next;
      end
    end
  end

endmodule
