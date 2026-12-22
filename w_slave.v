// transfer data to/from memory or TinyML (according to ARM core) and report
// result of transfer to WISHBONE master
//
// for writes to A_DATA and W_DATA transfer all 32 data bits to TinyML
// for reads from STATUS and RESULT return TinyML's 32-bit PRDATA value
// if data transfer unsuccessful report it to WISHBONE master

module w_slave(rst_i, clk_i, dat_i, adr_i, tagn_i, we_i, stb_i, cyc_i, mem_adr_o, mem_r_o, mem_w_o, TinyML_sel_o, TinyML_w_o, dat_o, tagn_o, ack_o, dataBus, tinyml_paddr);

input rst_i, clk_i, tagn_i, we_i, stb_i, cyc_i;
input [31:0] dat_i;
input [25:0] adr_i;
output reg [25:0] mem_adr_o;
output reg mem_r_o, mem_w_o, TinyML_sel_o, TinyML_w_o, tagn_o;
output reg ack_o;
output reg [31:0] dat_o;
output reg [25:0] tinyml_paddr;
inout [31:0] dataBus;

// check adr_i to see what type of command
// check if instruction is memory access

always @(*)
begin

mem_r_o = 0;
mem_w_o = 0;
tagn_o = 0;
TinyML_sel_o = 0;
TinyML_w_o = 0;
mem_adr_o = adr_i;
tinyml_paddr = adr_i;

// need to ensure that request to change outputs are valid
if (cyc_i & stb_i & ~ack_o)
begin
if (adr_i[25:16] == 0 & ~we_i)
begin
	// if memory access instruction then enable mem_r_o
	mem_r_o = 1;
	
end

// check to see if instruction is data/command write to TinyML
if (adr_i >= 26'h0010000 && adr_i <=26'h0010002)
begin
	// deliver AFIFO and WFIFO data to master
	TinyML_sel_o = 1;
	TinyML_w_o = 1;
		
end	

// check to see if instruction is result/status read from TinyML
if (adr_i >= 26'h0010003 && adr_i <= 26'h0010004)
begin
	// deliver RFIFO result from TinyML
	TinyML_sel_o = 1;
	TinyML_w_o = we_i;
end

end

end


assign dataBus = (cyc_i & stb_i & ~ack_o & we_i & (adr_i >= 26'h0010000 && adr_i <= 26'h0010004)) ? dat_i : 32'bz;



always @(posedge clk_i)
begin
	if (rst_i == 0)
	begin
		ack_o <= 0;
		dat_o <= 0;
	end
	else
	begin
		ack_o <= cyc_i & stb_i & ~ack_o;
		if ((cyc_i & stb_i & ~ack_o) && ~we_i)
		begin
			dat_o <= dataBus;
		end
	end
end

endmodule
