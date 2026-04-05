`define threshold 100000//define R valid threshold ,nearly to zero,R >> 0,then it is harris corner
`timescale 1ns / 1ps

module harris_score(
  input clk, 
  //input signed [15:0] Gx[0:3][0:3], 
  //input signed [15:0] Gy[0:3][0:3], 
  input signed[255:0] Gx_flat,
  input signed [255:0] Gy_flat,
  input [63:0] count,
  output reg [63:0] R, 
  output reg[63:0] harris_count,
  output rdy);

wire signed [63:0] Matrix[0:1][0:1];
wire signed [63:0]  det;
wire signed [63:0] trace;
wire signed [63:0] R_;
wire signed [63:0] trace_sq;
wire signed [63:0] trace_sq_scaled;
reg signed [15:0] Gx[0:3][0:3];
reg signed [15:0] Gy [0:3][0:3];
integer i;
integer j;
integer p;
integer q;
always @(*) begin
    for(p=0; p<4; p=p+1) begin
        for(q=0; q<4; q=q+1) begin
            Gx[p][q]=Gx_flat[((p * 4 + q) * 16) +: 16] ;
            Gy[p][q]=Gy_flat[((p * 4 + q) * 16) +: 16];
        end
    end
end
assign Matrix[0][0] = Gx[0][0]*Gx[0][0] + Gx[0][1]*Gx[0][1] + Gx[0][2]*Gx[0][2] + Gx[0][3]*Gx[0][3] + Gx[1][0]*Gx[1][0] + Gx[1][1]*Gx[1][1] + Gx[1][2]*Gx[1][2] + Gx[1][3]*Gx[1][3] + Gx[2][0]*Gx[2][0] + Gx[2][1]*Gx[2][1] + Gx[2][2]*Gx[2][2] + Gx[2][3]*Gx[2][3] + Gx[3][0]*Gx[3][0] + Gx[3][1]*Gx[3][1] + Gx[3][2]*Gx[3][2] + Gx[3][3]*Gx[3][3];
assign Matrix[0][1] = Gx[0][0]*Gy[0][0] + Gx[0][1]*Gy[0][1] + Gx[0][2]*Gy[0][2] + Gx[0][3]*Gy[0][3] + Gx[1][0]*Gy[1][0] + Gx[1][1]*Gy[1][1] + Gx[1][2]*Gy[1][2] + Gx[1][3]*Gy[1][3] + Gx[2][0]*Gy[2][0] + Gx[2][1]*Gy[2][1] + Gx[2][2]*Gy[2][2] + Gx[2][3]*Gy[2][3] + Gx[3][0]*Gy[3][0] + Gx[3][1]*Gy[3][1] + Gx[3][2]*Gy[3][2] + Gx[3][3]*Gy[3][3];
assign Matrix[1][0] = Gx[0][0]*Gy[0][0] + Gx[0][1]*Gy[0][1] + Gx[0][2]*Gy[0][2] + Gx[0][3]*Gy[0][3] + Gx[1][0]*Gy[1][0] + Gx[1][1]*Gy[1][1] + Gx[1][2]*Gy[1][2] + Gx[1][3]*Gy[1][3] + Gx[2][0]*Gy[2][0] + Gx[2][1]*Gy[2][1] + Gx[2][2]*Gy[2][2] + Gx[2][3]*Gy[2][3] + Gx[3][0]*Gy[3][0] + Gx[3][1]*Gy[3][1] + Gx[3][2]*Gy[3][2] + Gx[3][3]*Gy[3][3];
assign Matrix[1][1] = Gy[0][0]*Gy[0][0] + Gy[0][1]*Gy[0][1] + Gy[0][2]*Gy[0][2] + Gy[0][3]*Gy[0][3] + Gy[1][0]*Gy[1][0] + Gy[1][1]*Gy[1][1] + Gy[1][2]*Gy[1][2] + Gy[1][3]*Gy[1][3] + Gy[2][0]*Gy[2][0] + Gy[2][1]*Gy[2][1] + Gy[2][2]*Gy[2][2] + Gy[2][3]*Gy[2][3] + Gy[3][0]*Gy[3][0] + Gy[3][1]*Gy[3][1] + Gy[3][2]*Gy[3][2] + Gy[3][3]*Gy[3][3];
//harris score calculation
//R = det - 0.04*trace^2

assign det = Matrix[0][0]*Matrix[1][1] - Matrix[0][1]*Matrix[1][0];
assign trace = Matrix[0][0]+ Matrix[1][1];
assign trace_sq = 5*trace*trace;
assign trace_sq_scaled = trace_sq[63:7];
assign R_ = det-trace_sq_scaled;
reg [63:0]harris_last_count=64'd0;
parameter harris_threshold=4;
parameter patch_width=16;
reg [3:0]patch_matrix[0:31][0:31];
reg [8:0] x_pos;//0-511
reg [8:0] y_pos;//0-511
reg [7:0]patch_i;//i index patch
reg [7:0]patch_j;//j index patch
parameter patch_max_harris=1;
initial begin
    for (i = 0; i < 32; i = i + 1) begin
        for (j = 0; j < 32; j = j + 1) begin
            patch_matrix[i][j] = 4'd0; // 全部清零
        end
    end
end
always@(posedge clk) begin
  R<=R_; 
  if ($signed(R_)> `threshold)begin
    if(count-harris_last_count>harris_threshold)begin
            y_pos<=count[17:9];
            x_pos<=count[8:0];
            patch_i<=x_pos[8:4];
            patch_j<=y_pos[8:4];
            if (patch_matrix[patch_i][patch_j]<patch_max_harris)begin
                patch_matrix[patch_i][patch_j]<=patch_matrix[patch_i][patch_j]+1;
                harris_count<=count;
                $write(" %d \n",harris_count);//print the value of chosed harris_count 
                harris_last_count<=count;
            end           
            // harris_count<=count;
            // $write(" %d \n",harris_count);//print the value of chosed harris_count 
            // harris_last_count<=count;
    end
    end
end

endmodule