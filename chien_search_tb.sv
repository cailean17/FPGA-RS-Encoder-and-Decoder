module rs_chien_search_tb;

logic [7:0] sigma [16:0] = {
    8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
    8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h51, 8'h69, 8'h01
};

logic rst = 1;
logic clk = 1;

rs_chien_search #(
  .BUFFER_BYTE_SIZE(255)
) bm_calc (
  .sigma(sigma),
  .clk(clk),
  .calculated_bm(1),
  .sigma_size(2), 
  .rst(rst)
);

always #25 clk = ~clk;

initial begin
  #50
  rst = 0;
end
endmodule


