module reservation_queue
import rv32i_types::*;
# (
    parameter NUM_REG = 4;
)
(   
    input logic rst, clk, 
    input logic we, re,
    input rn_dp_t wdata,
    output rn_dp_t rdata,
    output logic full, not_ready
);

logic v[NUM_REG];
logic [$bits(rn_dp_t)-1:0] data[NUM_REG];
integer r_i;
integer w_i;



// always comb logic to select potential read pointer and potential write pointer (use for loop)
always_comb begin
    // w_i logic -> look for valid v == 0
    w_i = -1;
    for(integer i = 0; i < NUM_REG; i++) begin
        if(v[i] == 1'b0) begin
            w_i = i;
            break;
        end
        else if(i == NUM_REG) begin
            full = 1'b1;
        end
    end

    r_i = -1;
    // r_i logic -> look for v == 1 and operands ready
    for(integer i = 0; i < NUM_REG; i++) begin
        if(v[i] == 1'b1) begin
            if(data[i].rs1_ready == 1'b1 && data[i].rs2_ready == 1'b1) begin
                r_i = i;
                break;
            end
        end
    end
end


always_ff @(posedge clk) begin
    // On reset, assign architectural registers to physical ones in order
    if (rst) begin
        for (integer i = 0; i < NUM_REG; ++i) begin
            v[i] <= 1'b0;
            data[i] <= '0;
        end
    end
    else begin
        // potentially pop
        if (r_i != -1) begin
            if(re) begin
                rdata <= data[r_i];
                v[r_i] <= 1'b0;
            end
        end
        else begin
            not_ready <= 1'b0;
        end
        // potentially push
        if (w_i != -1) begin
            if(we) begin
                v[w_i] <= 1'b1;
                data[w_i] <= wdata;
            end
        end
    end
end

endmodule