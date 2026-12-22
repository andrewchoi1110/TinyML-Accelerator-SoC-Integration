// generic fifo module for three diff fifos in tinyml:
// activation fifo, weight fifo, result fifo

module fifo(clk, clear_b, wdata, rdata, wr_en, rd_en, full, empty);

input [31:0] wdata;
input clk, clear_b, wr_en, rd_en;
output full, empty;
output [31:0] rdata;

// actual fifo buffer -> 4 elements, each 32 bits wide
reg [31:0] fifo[0:3];
// pointer for writing to fifo -> 2 bit register for 4 possible entry spots
reg [1:0] writeptr;
// pointer for reading in fifo -> 2 bit register for 4 possible entry spots
reg [1:0] readptr;
// counter to check if we've hit the end of the fifo
reg [2:0] count;

always @(posedge clk) begin
	// check negative level sensitive synchronous reset, clear_b
	if (~clear_b)
	begin
		writeptr <= 2'b00;
		readptr <= 2'b00;
		count <= 0;
	end
	else begin
	// write into fifo
	if (~full)
	begin
		if (wr_en)
		begin
			fifo[writeptr] <= wdata;
			// increment writeptr
			writeptr <= writeptr + 2'b01;			
		end
	end
	// if full simply retain value from previous clock cycle
	
	// read from fifo
	if (~empty)
	begin
		if (rd_en)
		begin
			// increment readptr
			readptr <= readptr + 2'b01;
			
		end
	end
	if (~empty & rd_en & ~(wr_en & ~full)) 
	begin
		// if only a read is enabled
		count <= count - 3'b01;
	end
	else if (~(rd_en & ~empty) & ~full & wr_en)
	begin
		// if only a write is enabled
		count <= count + 3'b01;
	end
	// if both write and reads are enabled then count remains the same

end

end

// should be immediate outside of clock cycle
assign full = (count == 3'b100);
assign empty = (count == 3'b000);
assign rdata = fifo[readptr];

endmodule
