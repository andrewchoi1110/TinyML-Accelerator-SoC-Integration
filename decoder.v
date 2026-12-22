// tinyml communicates with APB
// NOTE: processor = master, tinyml = accelerator = slave
// look at PADDR[2:0] to determine what happens in tinyml

module decoder(PSEL, PWRITE, PRDATA, PADDR, activationwrite, weightwrite, resultempty, busy, resultfull, resultdata, commandwrite, resultread);

input PSEL, PWRITE, busy, resultempty, resultfull;
input [25:0] PADDR;
input [31:0] resultdata;
output reg [31:0] PRDATA;
output reg activationwrite;
output reg weightwrite;
output reg commandwrite;
output reg resultread;

// retrieve PADDR[2:0] for address decoding
wire [2:0] addr = PADDR[2:0];

always @(*) begin
// default values to prevent latching
activationwrite = 0;
weightwrite = 0;
commandwrite = 0;
resultread = 0;
PRDATA = 32'b0;

if (addr == 3'b000)
begin
	// check PSEL to ensure that PCLK edge is high
	// check PWRITE to check write enable
	if (PSEL == 1 & PWRITE == 1)
	begin
		activationwrite = 1;
	end
	
end

else if (addr == 3'b001)
begin
	if (PSEL == 1 & PWRITE == 1)
	begin
		weightwrite = 1;
	end
end

else if (addr == 3'b010)
begin
	if (PSEL == 1 & PWRITE == 1)
	begin
		commandwrite = 1;	
	end
end

else if (addr == 3'b011)
begin
	if (PSEL == 1 &  PWRITE == 0)
	begin
		PRDATA = {29'b0, resultfull, resultempty, busy};
	end
end

else if (addr == 3'b100)
begin
	if (PSEL == 1 & PWRITE == 0)
	begin
		resultread = 1;
		PRDATA = resultdata;
	end
end

end
endmodule
