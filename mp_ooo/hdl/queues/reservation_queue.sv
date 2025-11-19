// module reservation_queue
// import rv32i_types::*;
// import centralized_params::*;
// # (
//     parameter DEPTH = 4,
//     parameter WIDTH = 32,
//     parameter ADDR_WIDTH = $clog2(DEPTH)
// )
// (   
//     input logic rst, clk, 
//     input logic we, re,
//     input logic [WIDTH-1:0] wdata,
//     output logic [WIDTH-1:0] rdata,
//     output logic full, not_ready,
//     input logic [PADDR_WIDTH:0] paddr_index,
//     input logic index_enable
// );

// logic v[DEPTH];
// logic [WIDTH-1:0] data[DEPTH];
// logic [1:0] ready[DEPTH];
// integer r_i;
// integer w_i;
// integer index_i;
// integer make_ready; // 0 for neither, 1 for rs1, 2 for rs2



// // always comb logic to select potential read pointer and potential write pointer (use for loop)
// always_comb begin
//     // w_i logic -> look for valid v == 0
//     w_i = -1;
//     full = '0;
//     for(integer unsigned i = 0; i < DEPTH; i++) begin
//         if(v[i] == 1'b0) begin
//             w_i = i;
//             break;
//         end
//         else if(i == DEPTH) begin
//             full = 1'b1;
//         end
//     end

//     r_i = -1;
//     // r_i logic -> look for v == 1 and operands ready
//     for(integer i = 0; i < DEPTH; i++) begin
//         if(v[i] == 1'b1) begin
//             if(ready[i][0] == 1'b1 && ready[i][1] == 1'b1) begin      // Will eventually be rs1_ready and rs2_ready
//                 r_i = i;
//                 break;
//             end
//         end
//     end

//     // Indexing logic, look for valid register where paddr matches paddr_index
//     index_i = -1;
//     make_ready = 0;
//     for(integer i = 0; i < DEPTH; i++) begin
//         if(v[i] == 1'b1) begin
//             if(data[i].rs1 == paddr_index) begin        // What if same paddr in two spots in reservation queue? (update all?)
//                 index_i = i;
//                 make_ready = 1;
//             end
//             else if(data[i].rs2 == paddr_index) begin
//                 index_i = i;
//                 make_ready = 2;
//             end
//         end
//     end
// end


// always_ff @(posedge clk) begin
//     // On reset, assign architectural registers to physical ones in order
//     if (rst) begin
//         for (integer i = 0; i < DEPTH; ++i) begin
//             v[i] <= 1'b0;
//             data[i] <= '0;
//             ready[i] <= '0;
//         end
//     end
//     else begin
//         not_ready <= '0;
//         // potentially pop
//         if (r_i != -1) begin
//             if(re) begin
//                 rdata <= data[r_i];
//                 v[r_i] <= 1'b0;
//                 not_ready <= 1'b1;
//                 ready[r_i] <= '0;
//             end
//         end
//         else begin
//             not_ready <= 1'b0;
//         end
//         // potentially push
//         if (w_i != -1) begin
//             if(we) begin
//                 v[w_i] <= 1'b1;
//                 data[w_i] <= wdata;
//                 // ready[r_i][0] <= wdata.rs1_ready;
//                 // ready[r_i][1] <= wdata.rs2_ready;
//             end
//         end

//         // potentially index
//         if(index_enable) begin
//             if(index_i != -1) begin
//                 if(make_ready == 1) begin
//                     ready[index_i][0] = 1'b1;        //rs1_ready
//                 end
//                 else if(make_ready == 2) begin
//                     data[index_i][1] = 1'b1;        // rs2_ready
//                 end     
//             end
//         end
//     end
// end

// endmodule
