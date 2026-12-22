module control (command, clk, busy, clear_b, pwdata, acc_clr, acc_en, pop, rwrite, aempty, wempty, rfull);

input command, clk, clear_b, aempty, wempty, rfull;
input [1:0] pwdata;
output busy, acc_clr, acc_en, pop, rwrite;

reg [1:0] state;
reg [1:0] nextstate;
reg [1:0] veclength;
reg [1:0] counter;
reg pending;
reg [1:0] pendingword;
localparam idle = 2'b00;
// idle state already contains the activation and weight elements in fifo ->
// waiting for command write
localparam load = 2'b01;
// load is activated when command write == 1
localparam compute = 2'b10;
// compute calculates dot product
localparam done = 2'b11;
// done is when dot products have been calculated

wire computework = (state == compute) && !aempty && !wempty && !(counter == 2'b00 && rfull);

always @(posedge clk)
begin
	// if synchronous reset is activated
	if (clear_b == 1'b0)
	begin
		state <= idle;
		veclength <= 2'b00;
		counter <= 2'b00;
		pendingword <= 2'b00;
		pending <= 1'b0;

	end

	else
	begin
		// if there is a command waiting 
		if (state == done && pending == 1'b1)
		begin
			veclength <= pendingword;
			pending <= 1'b0;
		end
		if (command == 1'b1)
		begin
		// start immediately if no word is waiting
		if (state == idle || (state == done && pending == 1'b0))
		begin
		veclength <= pwdata;
		end
		// if no word pending
		else if (pending == 1'b0 || state == done)
		begin
			pending <= 1'b1;
			pendingword <= pwdata;
		end

		end

		
	if (state == load)
	begin
		counter <= veclength;
	end

	if (computework)
	begin
		counter <= counter - 1;
	end	
		state <= nextstate;
		
	end

	
end

always @(*)
begin
	nextstate = state;
	case (state)
		idle: if (command) nextstate = load;
		else nextstate = idle;
		
		load: 
		begin
		nextstate = compute;
		end

		// compute should only do work if both fifos have data and
		// result fifo has room
		compute:
		begin
		if (computework == 1'b1 && counter == 2'b00) 
		begin
			nextstate = done;
			
		end
		else
		begin	
			nextstate = compute;
		end
		end
	
		done:
		if (pending || command) nextstate = load;
		else nextstate = idle;

		
	endcase
		
				
end

assign acc_clr = (state == load);
assign busy = (state == load || state == compute || pending);
assign acc_en = computework;
assign pop = computework;
assign rwrite = (computework && counter == 0);

endmodule


