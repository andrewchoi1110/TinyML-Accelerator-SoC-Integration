// communication between ARM core to wishbone slave (or vice-versa)

module w_master(rst_i, clk_i, mem_req, mwr_arm, memoryRead, memoryWrite, addressBus, dat_i, ack_i, tagn_i, adr_o, dat_o, we_o, stb_o, cyc_o, tagn_o, dataBus);

inout [31:0] dataBus;

input rst_i, clk_i, mem_req, mwr_arm, memoryRead, memoryWrite, tagn_i, ack_i;
input [25:0] addressBus;
input [31:0] dat_i;

output reg we_o;
output stb_o, cyc_o, tagn_o;
output reg [25:0] adr_o;
output reg [31:0] dat_o;

reg busy;
reg[31:0] rdata;
reg [25:0] last_adr;
reg last_r, last_w;

assign tagn_o = 1'b0;

wire new_access = (memoryRead | memoryWrite) & ((addressBus !=last_adr) | (memoryRead != last_r) | (memoryWrite != last_w));

assign stb_o = busy;
assign cyc_o = busy;

assign dataBus = (memoryRead & ~memoryWrite) ? rdata: 32'bz;

always @(posedge clk_i)
begin
	// if reset enabled then reset outputs
	if (rst_i == 1'b0)
	begin
		busy <= 1'b0;
		we_o <= 1'b0;
		adr_o <= 26'b0;
		dat_o <= 32'b0;
		rdata <= 32'b0;
		last_adr <= 26'b0;
		last_r <= 1'b0;
		last_w <= 1'b0;
	end
	
	else if (busy)
	begin
		// instruction read: ARM -> master -> slave -> memory
		if (ack_i == 1'b1)
		begin
			busy <= 1'b0;
			if (we_o == 1'b0)
			begin
				rdata <= dat_i;
			end
		end

	end	

	else if (new_access)
	begin
		busy <= 1'b1;
		adr_o <= addressBus;
		we_o <= memoryWrite;
		dat_o <= dataBus;
		last_adr <= addressBus;
		last_r <= memoryRead;
		last_w <= memoryWrite;
	end
end

endmodule
