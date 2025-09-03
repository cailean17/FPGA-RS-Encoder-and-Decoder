module uart_buffer #(
  parameter BUFFER_BYTE_SIZE = 255
) (
  input logic clk,
  input logic rst,
  input logic [7:0] byte_in,
  input logic buffer_write_ready,
  output logic buffer_full = 0,
  output logic buffer_write_complete
);

  logic [7:0] byte_count = 0;
  logic [7:0] buffer [0:BUFFER_BYTE_SIZE-1];
  
  // Edge detection
  logic buffer_write_ready_prev;
  logic buffer_write_edge;

  // Edge detector: rising edge of buffer_write_ready
  always_ff @(posedge clk) begin
    buffer_write_ready_prev <= buffer_write_ready;
    buffer_write_edge <= buffer_write_ready && ~buffer_write_ready_prev;
  end

  //RS_Syndrome Calculator
  logic rs_calculation = 0; 

  rs_syndrome #(
    .rs_N(255),
    .rs_K(223),
    .primitive_polynomial(9'h11D);
    .BUFFER_BYTE_SIZE(255)
  ) syndrome_calc (
    .buffer(buffer),
    .clk(clk),
    .rst(rst),
    .calculated(rs_calculation)
  )

  always_ff @(posedge clk) begin
    buffer_write_complete <= 0;
    if(~buffer_full && buffer_write_edge) begin
      buffer[byte_count] <= byte_in; 
      if(byte_count == BUFFER_BYTE_SIZE-1) begin
        buffer_full <= 1;
        byte_count <= 0;
        
      end else begin
        byte_count <= byte_count + 1;
      end
      buffer_write_complete <= 1;
    end
  end


endmodule

