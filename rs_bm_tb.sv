module rs_bm_tb;
  
logic [8:0] syndrome [0:31] = {
   9'h0C5, 9'h0BA, 9'h068, 9'h074, 9'h045, 9'h006, 9'h0DB, 9'h0C6,
    9'h001, 9'h0A8, 9'h015, 9'h08E, 9'h0A8, 9'h0A9, 9'h06D, 9'h069,
    9'h0F5, 9'h0FD, 9'h0FE, 9'h0D5, 9'h029, 9'h070, 9'h026, 9'h00D,
    9'h07C, 9'h006, 9'h0E3, 9'h0CC, 9'h0FE, 9'h0E8, 9'h051, 9'h000
};


logic rst = 1;
logic clk = 0;
logic calculated_bm;
logic calculated_syndromes; 

rs_bm #(
  .rs_N(255),
  .rs_K(223),
  .primitive_polynomial(9'h11d),
  .BUFFER_BYTE_SIZE(255)
) bm_calc (
  .syndrome(syndrome),
  .calculated(calculated),
  .calculated_syndromes(calculated_syndromes),
  .clk(clk),
  .rst(rst)
);

always #25 clk = ~clk;

initial begin
  #50
  rst = 0;
end
endmodule

