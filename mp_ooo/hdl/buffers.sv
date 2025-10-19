module buffer_queue #(
    parameter   DEPTH = 3,
    parameter   WIDTH = 32
) (
    input   clk,
    input   rst,
    input   push,
    input   pop,
    input   din[WIDTH-1:0],
    output  dout[WIDTH-1:0],
    output  full
);

logic [DEPTH-1:0] pointer, pointer_next;
logic [WIDTH-1:0] data_array[DEPTH**2];
logic full_reg, full_reg_next;
integer i;

assign dout = data_array[0];
assign full = full_reg;
assign pointer_next = (full) ? pointer : (pop & push) ? pointer : (pop) ? pointer - 'd1 : (push) ? pointer + 'd1 : pointer;
assign full_reg_next = (push & ~pop && pointer_next == '1) ? 1'b1 : 1'b0; 
alwasy_ff @(posedge clk) begin
    if (rst) begin
        pointer <= DEPTH'b0;
        for (i = 0; i < WIDTH; ++i) data_array[i] <= WIDTH'b0;
        full_reg <= 1'b0;
    end
    else begin
        if (pop) begin
            for (i = 1; i < WIDTH; ++i) data_array[i-1] <= data_array[i];
            data_array[(DEPTH**2) - 'd1] <= WIDTH'b0;
        end
        if (push) begin
            data_array[pointer] <= din;
        end
        pointer <= pointer_next;
        full_reg <= full_reg_next;
    end
end

endmodule

// module buffer_stack #(
//     parameter   DEPTH = 3,
//     parameter   WIDTH = 32
// ) (
//     input   clk,
//     input   rst,
//     input   push,
//     input   pop,
//     input   din[WIDTH-1:0],
//     output  dout[WIDTH-1:0],
//     output  full
// );

// logic [DEPTH-1:0] pointer;
// logic [WIDTH-1:0] data_array[DEPTH**2];

// assign dout = data_array['1];
// assign full = full_reg;

// endmodule