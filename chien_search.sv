module rs_chien_search #(
  parameter BUFFER_BYTE_SIZE = 255,
  parameter rs_N = 255,
  parameter rs_K = 223,
  parameter primitive_polynomial = 9'h11D
) (
  input logic clk, 
  input logic rst,
  input logic [7:0] sigma [16:0],
  input logic calculated_bm,
  input logic [4:0] sigma_size, //0-indexed length of error locator polynomial
  output logic [7:0] error_pos [16:0]
);

typedef enum logic [2:0] {
  LOAD_ELEMENT,
  CALC_VALUE,
  UPDATE_ROOTS,
  FINISHED
} state_t;

logic [7:0] log_table [255:0];
logic [7:0] antilog_table [255:0];
logic [8:0] element;

initial begin
  element = 8'h1; // a^0 = 1
  for (int i = 0; i <= rs_N; i++) begin
    antilog_table[i] = element;   
    log_table[element] = i; 

    element = element << 1;
    if (element & 9'h100) begin
      element = element ^ primitive_polynomial;
    end
    element = element[7:0];  
  end
end

state_t state = LOAD_ELEMENT;
logic [4:0] error_no = 0; 
logic [8:0] evaluate_at = 0;
logic [7:0] summed_coefficient;
logic [7:0] second_coefficient = 15;
logic [7:0] mult = 0;
logic [7:0] sum = 0;  
logic [7:0] log_summed_coefficient = 0; 


//combinational horners method:
always_comb begin
  log_summed_coefficient = log_table[summed_coefficient];
  mult = antilog_table[((254- evaluate_at) + log_summed_coefficient) % 255];
  sum = mult ^ sigma[second_coefficient];
end

always_ff @(posedge clk or posedge rst) begin

  case (state)
    LOAD_ELEMENT: begin
      if(calculated_bm) begin
        summed_coefficient <= sigma[0];
        second_coefficient <= 1;
        state <= CALC_VALUE;
      end else begin
        state <= LOAD_ELEMENT;  
      end
    end
    FINISHED: begin
      
    end
    CALC_VALUE: begin
      if(summed_coefficient == 0) begin
        summed_coefficient <= sigma[second_coefficient];
        second_coefficient <= second_coefficient + 1;
      end else begin
        if(second_coefficient == sigma_size)begin
          state <= UPDATE_ROOTS;
        end else begin
          summed_coefficient <= sum;
          second_coefficient <= second_coefficient + 1;
        end
      end
    end
    UPDATE_ROOTS: begin
      if(sum == 0)begin
        error_pos[error_no] <= evaluate_at;
        error_no <= error_no + 1;
      end
      if (evaluate_at == BUFFER_BYTE_SIZE - 1) begin
        state <= FINISHED;
      end else begin
        evaluate_at <= evaluate_at + 1;
        state <= LOAD_ELEMENT;
      end 
    end
  endcase

end

endmodule
