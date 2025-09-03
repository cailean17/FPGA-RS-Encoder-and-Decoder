
module rs_syndrome #(
  parameter rs_N = 255,
  parameter rs_K = 223,
  parameter primitive_polynomial = 9'h11D, // (1) implied 00011101 x8 + x4 + x3 + x2 + 1
  parameter BUFFER_BYTE_SIZE = 255
) (

  input logic test,
  input logic [7:0] buffer [0:BUFFER_BYTE_SIZE-1],
  input logic clk, 
  input logic rst,
  output logic [8:0] syndromes [31:0],
  output logic calculated
);

//create log/antilog tables

logic [($clog2(rs_N)-1):0] log_table [254:0];
logic [($clog2(rs_N)-1):0] antilog_table [254:0];

logic [8:0] element;

initial begin
  element = 8'h1; // a^0 = 1
  for (int i = 0; i < rs_N; i++) begin
    antilog_table[i] = element;   
    log_table[element] = i; 

    element = element << 1;
    if (element & 9'h100) begin
      element = element ^ primitive_polynomial;
    end

    element = element[7:0];  // <-- Add this line to keep element 8-bit only!
  end
end

//Syndrome Calculation Evaluate S_i = r_j(alpha_i)^j = alpha ^ (log(r_j) + (i*j)) % 255
logic [5:0] syndrome_number = 1; 
logic [7:0] buffer_byte_count = 1;
logic [15:0] curr_exp = 1;


//internal
logic [7:0] log_rj;
logic [7:0] term_exp;  
logic [7:0] mult;
logic [7:0] current_byte;

//keep track of current values
always_comb begin
  assign current_byte     = buffer[BUFFER_BYTE_SIZE - 1 - buffer_byte_count];
  if (buffer[buffer_byte_count] != 0) begin
    assign log_rj   = log_table[current_byte];
    assign term_exp = (log_rj + (curr_exp)) % 255;
    assign mult     = antilog_table[term_exp];
  end
end

always_ff @(posedge clk or posedge rst) begin
  if(rst)begin
    for (logic [5:0] i = 1; i <= 32; i++) begin
      syndromes[i] <= buffer[254];
    end
    calculated <= 0;
    syndrome_number <= 1; 
    //log_rj <= 0; 
    //term_exp <= 0;
    //mult <= 0; 
    buffer_byte_count <= 1;
  end

  if(~calculated && ~rst)begin
    if(syndrome_number == 6'b100001) begin 
      calculated <= 1;
    end else begin
      if(buffer_byte_count == 255) begin
        // syndrome i finished
        //log_rj <= 0; 
        //term_exp <= 0;
        //mult <= 0;
        syndrome_number <= syndrome_number + 1;
        curr_exp <= syndrome_number + 1;
        buffer_byte_count <= 1;

      end else begin
        syndromes[syndrome_number] <= syndromes[syndrome_number] ^ mult; //XOR = addition
        //log_rj <= log_table[buffer[buffer_byte_count]]; 
        //term_exp <= (log_rj + curr_exp) % 255;
        //mult <= antilog_table[term_exp];
        buffer_byte_count <= buffer_byte_count + 1;
        curr_exp <= curr_exp + syndrome_number; 
      end
    end
  end
  else begin
    //send syndromes out

  end
  

end


endmodule



