`timescale 1ns / 1ps

module gradient(
    input reset,
    input win_valid,
    input clk, 
    input [287:0] window_flat, 
    output  reg signed[255:0] Gx_flat,
    output  reg  signed[255:0] Gy_flat
);
    genvar i;
    genvar j;
    integer p;
    integer q;
    integer m;
    integer n;
    
    wire signed[15:0] Gx_[0:3][0:3]; // Output wire from combinational block
    wire signed[15:0] Gy_[0:3][0:3];
    reg [7:0] window[0:5][0:5];

    reg signed[15:0] Gx_reg[0:3][0:3]; // pipeline registers
    reg signed[15:0] Gy_reg[0:3][0:3];
    reg signed[15:0]Gx[0:3][0:3];
    reg signed [15:0] Gy[0:3][0:3];
    wire fast_valid_wire;

    fast_detect fast_u (
        .window_flat(window_flat),
        .fast_valid(fast_valid_wire)
    );
    
    always @(*) begin
            for (m = 0; m < 6; m = m + 1) begin
                for (n = 0; n < 6; n = n + 1) begin
                    window[m][n] = window_flat[((m * 6 + n) * 8) +: 8];
                end
            end
    end
    always @(*) begin
        for(p=0; p<4; p=p+1) begin
            for(q=0; q<4; q=q+1) begin
                Gx_flat[((p * 4 + q) * 16) +: 16] = Gx_reg[p][q];
                Gy_flat[((p * 4 + q) * 16) +: 16] = Gy_reg[p][q];
            end
        end
    end
    generate   // Computing gradient entries in parallel (Combinational logic)
        for(i=2'd0;i<=2'd3;i=i+2'd1) begin
            for(j=2'd0;j<=2'd3;j=j+2'd1) begin
                    win_multiply wm(.i(i[1:0]),.j(j[1:0]),.window_flat(window_flat),.resultx(Gx_[i][j]),.resulty(Gy_[i][j]));

                
//                win_multiply wm(.i(i[1:0]),.j(j[1:0]),.window_flat(window_flat),.resultx(Gx_[i][j]),.resulty(Gy_[i][j]));
            end
        end

    endgenerate
    always@(posedge clk) begin // Updating Pipeline registers at clock edge
                 
       for(p=0;p<4;p=p+1) begin
            for(q=0;q<4;q=q+1) begin
                if(reset) begin
                    Gx_reg[p][q] <= 0;
                    Gy_reg[p][q] <= 0;
                end
                else if(win_valid &fast_valid_wire) begin
                    Gx_reg[p][q] <= Gx_[p][q];
                    Gy_reg[p][q] <= Gy_[p][q];
                end
                else begin
                    Gx_reg[p][q] <= 0;
                    Gy_reg[p][q] <= 0;
                
                end
              
            end 
        end
    end     

endmodule

module win_multiply(
    input[1:0] i,
    input[1:0] j,
    //input[7:0] window[0:5][0:5],
    input [287:0] window_flat,
    output[15:0] resultx,
    output[15:0] resulty
);
    integer p;
    integer q;
    reg [7:0] window[0:5][0:5];
    always @(*)begin
        for (p=0;p<6;p=p+1)begin
            for (q=0;q<6;q=q+1)begin
                window[p][q]=window_flat[((p*6+q)*8)+:8];
            end
        end

    end
    assign resultx = 1*(window[i+0][j+0]) -1*window[i+0][j+2] + 2*(window[i+1][j+0]) -2*window[i+1][j+2] + 1*(window[i+2][j+0]) -1*window[i+2][j+2];
    assign resulty = 1*(window[i+0][j+0]) -1*window[i+2][j+0] + 2*(window[i+0][j+1]) -2*window[i+2][j+1] + 1*(window[i+0][j+2]) -1*window[i+2][j+2];
    
endmodule

module fast_detect #(
    parameter THRESH = 20,
    parameter N = 8
)(
    input [287:0] window_flat,
    output reg fast_valid
);

    integer i;

    reg [7:0] window[0:5][0:5];
    reg [7:0] center;

    reg bright[0:11];
    reg dark[0:11];

    reg [23:0] bright_ext;
    reg [23:0] dark_ext;
    integer p,q;
    always @(*) begin
        for (p=0;p<6;p=p+1)
            for (q=0;q<6;q=q+1)
                window[p][q] = window_flat[((p*6+q)*8)+:8];
    end
    integer k;
    reg [11:0] bright_vec;
    reg [11:0] dark_vec;
    always @(*) begin
        center = window[2][2];
        bright[0]  = (window[0][2] > center + THRESH);
        bright[1]  = (window[0][3] > center + THRESH);
        bright[2]  = (window[1][4] > center + THRESH);
        bright[3]  = (window[2][5] > center + THRESH);
        bright[4]  = (window[3][5] > center + THRESH);
        bright[5]  = (window[4][4] > center + THRESH);
        bright[6]  = (window[5][3] > center + THRESH);
        bright[7]  = (window[5][2] > center + THRESH);
        bright[8]  = (window[4][1] > center + THRESH);
        bright[9]  = (window[3][0] > center + THRESH);
        bright[10] = (window[2][0] > center + THRESH);
        bright[11] = (window[1][1] > center + THRESH);

        dark[0]  = (window[0][2] < center - THRESH);
        dark[1]  = (window[0][3] < center - THRESH);
        dark[2]  = (window[1][4] < center - THRESH);
        dark[3]  = (window[2][5] < center - THRESH);
        dark[4]  = (window[3][5] < center - THRESH);
        dark[5]  = (window[4][4] < center - THRESH);
        dark[6]  = (window[5][3] < center - THRESH);
        dark[7]  = (window[5][2] < center - THRESH);
        dark[8]  = (window[4][1] < center - THRESH);
        dark[9]  = (window[3][0] < center - THRESH);
        dark[10] = (window[2][0] < center - THRESH);
        dark[11] = (window[1][1] < center - THRESH);


        for (k = 0; k < 12; k = k + 1) begin
            bright_vec[k] = bright[k];
            dark_vec[k] = dark[k];
        end
        
        bright_ext = {bright_vec, bright_vec};
        dark_ext = {dark_vec, dark_vec};
        fast_valid = 0;
        // continous detecting N bright or dark
        for (i=0;i<12;i=i+1) begin
            if (&bright_ext[i +: N])
                fast_valid = 1;
            if (&dark_ext[i +: N])
                fast_valid = 1;
        end
    end

endmodule
