`timescale 1ns/1ps

module register #(parameter WIDTH = 32)(
    input clk,
    input reset,
    input en,
    input [WIDTH-1:0] d,
    output reg [WIDTH-1:0] q
);
    // THÊM INITIAL BLOCK
    initial begin
        q = {WIDTH{1'b0}};  // Khởi tạo tất cả bit = 0
    end
    
    always @(posedge clk or posedge reset) begin
        if (reset)
            q <= {WIDTH{1'b0}};  // Reset về 0
        else if (en)
            q <= d;
    end
endmodule