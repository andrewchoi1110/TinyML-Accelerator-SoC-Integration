// 4 lanes of 8x8 multipliers -> 1 byte from activation matrix 1 byte from
// weight matrix
// produces 16 bit partial product and summed into 32 bit accumulator to
// produce final 32 bit signed integer scalar value
module mac(clk, clear_b, activationval, weightval, sum, acc_en, acc_clr);

input clk, clear_b, acc_en, acc_clr;
input [31:0] activationval, weightval;
output [31:0] sum;

// retrieve 8 bit vals from activation matrix
wire signed [7:0] activation0 = $signed(activationval[7:0]);
wire signed [7:0] activation1 = $signed(activationval[15:8]);
wire signed [7:0] activation2 = $signed(activationval[23:16]);
wire signed [7:0] activation3 = $signed(activationval[31:24]);
// retrieve 8 bit vals from weight matrix
wire signed [7:0] weight0 = $signed(weightval[7:0]);
wire signed [7:0] weight1 = $signed(weightval[15:8]);
wire signed [7:0] weight2 = $signed(weightval[23:16]);
wire signed [7:0] weight3 = $signed(weightval[31:24]);

//16 bit partial product NOTE: RETAIN SIGNED VALUE
wire signed [15:0] p0 = activation0*weight0;
wire signed [15:0] p1 = activation1*weight1;
wire signed [15:0] p2 = activation2*weight2;
wire signed [15:0] p3 = activation3*weight3;

// accumulator register
reg signed [31:0] acc;
//32 bit scalar value
assign sum = acc + p0 + p1 + p2 + p3;

// MAC output can be
// 1) 4 vectors, each with 4 elements
// 2) 2 vectors, each with 8 elements
// 3) 1 vector, with 16 elements
// 4) 3 vectors, of sizes 4 elements, 8 elements, any order
// at clock cycle assign the sum to output reg
always @(posedge clk) 
begin
	// if clear enabled or if start of next dot product zero the
	// accumulator
	if (~clear_b || acc_clr)
	begin
		acc <= 32'sd0;
	end	
	else if (acc_en)
	begin
		acc <= sum;
	end
end
endmodule
