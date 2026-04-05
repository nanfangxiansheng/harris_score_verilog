`timescale 1ns / 1ps

module harrisDetector(input clk,
input reset,
input[7:0] pixel,
input pixel_valid,
output   [63:0] harris_count 
);

//wire[7:0] window[0:5][0:5]; 
wire [ 287:0]window_flat;
wire window_valid;
wire [255:0] Gx_flat ;
wire [255:0] Gy_flat;
//wire[15:0] Gx[0:3][0:3];
//wire[15:0] Gy[0:3][0:3];

wire[63:0] R;
wire rdy;
wire[63:0] count;

imageControl ic(.clk(clk),.reset(reset),.pixel(pixel),.pixel_valid(pixel_valid),.window_flat(window_flat),.window_valid(window_valid),.count(count));
gradient g(.clk(clk),.reset(reset),.win_valid(window_valid),.window_flat(window_flat),.Gx_flat(Gx_flat),.Gy_flat(Gy_flat));
harris_score h(.clk(clk), .Gx_flat(Gx_flat), .Gy_flat(Gy_flat), .R(R), .rdy(rdy),.count(count),.harris_count(harris_count));
endmodule