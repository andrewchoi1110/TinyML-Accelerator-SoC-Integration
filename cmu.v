// used to gate the clocks for interrupt sequencing
// generate appropriate clocks for ARM, TinyML, wish_master, wish_slave, and
// memory
// note that one ARM cycle = 4 clk cycles
// NEED TO GENERATE PHI1 AND PHI2 FROM CLK

module cmu(clk_i, clear_i, TinyML_intr_i, phi1, phi2, clk_o, clear_o);

input clk_i, clear_i;
// TinyML_intr_i[1] == tinyml_afull (activation fifo is full)
// TinyML_intr_i[0] == tinyml_wfull (weight fifo is full)
input [1:0] TinyML_intr_i;

output reg phi1, phi2, clear_o;
output clk_o;

reg [1:0] clkcounter;
// main.v counts two rising phi1 edges before raising clear_o to 1
reg [1:0] countpulse;

always @(posedge clk_i)
begin
	if (clear_i == 0)
	begin
		phi1 <= 0;
		phi2 <= 0;
		clear_o  <= 0;
		clkcounter <= 2'b00;
		countpulse <= 2'b00;
	end
	else begin
	if ((TinyML_intr_i[1] == 1 || TinyML_intr_i[0] == 1) && clkcounter == 0)
	begin
		// halt both phi1 and phi2 if either fifo is full
		phi1 <= 1'b0;
		phi2 <= 1'b0;
	end
	else
	begin
		// at first clk rising edge trigger phi1
		if (clkcounter == 2'b00)
		begin
			phi1 <= 1'b1;
			phi2 <= 1'b0;
			countpulse <= countpulse + 1;
		end
		// at second clk rising edge both phi1 and phi2 == 0
		else if (clkcounter == 2'b01)
		begin
			phi1 <= 1'b0;
			phi2 <= 1'b0;
		end
		// at third clk rising edge trigger phi2
		else if (clkcounter == 2'b10)
		begin
			phi1 <= 1'b0;
			phi2 <= 1'b1;
		end
		// at fourth clk rising edge both phi2 and phi2 == 0
		else if (clkcounter == 2'b11)
		begin
			phi1 <= 1'b0;
			phi2 <= 1'b0;
		end
		// increment clkcounter
		clkcounter <= clkcounter + 2'b01;
		
		// wait for 2nd phi1 rising edge to raise clear_o
		if (countpulse == 2'b10)
		begin
			clear_o <= 1'b1;
		end
	end
end

end

assign clk_o = clk_i;

endmodule
