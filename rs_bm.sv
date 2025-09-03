module rs_bm #(
  parameter rs_N = 255,
  parameter rs_K = 223,
  parameter primitive_polynomial = 9'h11D,
  parameter BUFFER_BYTE_SIZE = 255
) (
  input logic [8:0] syndrome [31:0],
  input logic clk, 
  input logic rst,
  input logic calculated_syndromes,
  output logic calculated,
  output logic [7:0] sigma [16:0]
);

typedef enum logic [2:0] {
  LOAD_SYNDROME,
  CALC_DISCREPANCY,
  PROCESS_UPDATE,
  POST_UPDATE,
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

    element = element[7:0];  // <-- Add this line to keep element 8-bit only!
  end
end

state_t state = LOAD_SYNDROME;

logic [5:0] syndrome_index = 0;
logic [5:0] index = 1;
logic [7:0] copy_og_sigma [16:0];
logic [7:0] backup_sigma [16:0];
logic [4:0] backup_sigma_index;
logic [4:0] L = 0;
logic [4:0] m = 1;
logic [10:0] delta = 1;
logic [10:0] discrepancy = 0;

logic [10:0] mult_discr = 'b0;
logic [10:0] log_ps = 'b0;
logic [10:0] log_si = 'b0;
logic [10:0] discr_term_exp = 'b0;
logic [10:0] previous_syndrome = 'b0;

always_comb begin
  if (syndrome_index >= index && sigma[index] != 0 && syndrome[syndrome_index - index] != 0 ) begin
    previous_syndrome = syndrome[syndrome_index - index];
    log_ps = log_table[previous_syndrome];
    log_si = log_table[sigma[index]];
    discr_term_exp = (log_ps + log_si) % 255;
    mult_discr = antilog_table[discr_term_exp];
  end else begin
    mult_discr = 0;
  end
end

// Correction logic
logic [10:0] log_discr, log_delta, log_discr_over_delta, discr_over_delta;
logic [4:0] target_index;
logic [10:0] log_b, log_diff, log_corr, correction;

always_comb begin
  if(delta != 0) begin
    log_discr = log_table[discrepancy];
    log_delta = log_table[delta];

    if (log_discr >= log_delta)
      log_discr_over_delta = log_discr - log_delta;
    else
      log_discr_over_delta = log_discr + 255 - log_delta;

    discr_over_delta = antilog_table[log_discr_over_delta % 255];
    target_index = backup_sigma_index + m;

    if (backup_sigma[backup_sigma_index] != 0 && discr_over_delta % 255 != 0) begin
      log_b = log_table[backup_sigma[backup_sigma_index]];
      log_diff = log_table[discr_over_delta];
      log_corr = (log_b + log_diff) % 255;
      correction = antilog_table[log_corr];
    end else begin
      correction = 0;
    end
  end else begin
    correction = 0;
  end
end

// Main FSM
always_ff @(posedge clk or posedge rst) begin
  if (rst) begin
    calculated <= 0; 
    L <= 0;
    m <= 1;
    delta <= 0;
    discrepancy <= 0;
    index <= 1;
    backup_sigma_index <= 0;
    syndrome_index <= 0;
    state <= LOAD_SYNDROME;
    for (int i = 0; i <= 16; i++) begin
      sigma[i] <= (i == 0) ? 8'h1 : 8'h0;
      backup_sigma[i] <= (i == 0) ? 8'h1 : 8'h0;
    end
  end else begin
    case (state)
      FINISHED: begin
        syndrome_index <= syndrome_index;
        calculated <= 1; 
      end

      LOAD_SYNDROME: begin
        if(calculated_syndromes) begin
          if(syndrome_index <= 31) begin
            discrepancy <= syndrome[syndrome_index];
            index <= 1;
            state <= CALC_DISCREPANCY;
          end else begin
            state <= FINISHED;
          end
        end
      end

      CALC_DISCREPANCY: begin
        if (index <= L) begin
          discrepancy <= discrepancy ^ mult_discr;
          index <= index + 1;
        end else begin
          if (discrepancy == 0) begin
            m <= m + 1;
            syndrome_index <= syndrome_index + 1;
            state <= LOAD_SYNDROME;
          end else begin
            state <= PROCESS_UPDATE;
            backup_sigma_index <= 0;
            for (int i = 0; i <= 16; i++) begin
              copy_og_sigma[i] <= sigma[i];
            end
          end
        end
      end

      PROCESS_UPDATE: begin   
        if (backup_sigma_index <= L) begin
          if (backup_sigma[backup_sigma_index] != 0) begin
            if (target_index <= 16) begin
              sigma[target_index] <= sigma[target_index] ^ correction;
            end else begin
              // Optionally: flag error or do nothing to avoid out-of-bounds write
              $display("Error: target_index %d out of range at time %t", target_index, $time);
            end
            //sigma[target_index] <= copy_og_sigma[target_index] ^ correction;
          end
          backup_sigma_index <= backup_sigma_index + 1;
        end else begin
          state <= POST_UPDATE;
        end
      end

      POST_UPDATE: begin
        if (2 * L <= syndrome_index) begin
          L <= syndrome_index + 1 - L;
          delta <= discrepancy;
          for (int i = 0; i <= 16; i++) begin
            backup_sigma[i] <= copy_og_sigma[i];
          end
          m <= 1;
        end else begin
          m <= m + 1;
        end

        syndrome_index <= syndrome_index + 1;
        state <= LOAD_SYNDROME;
      end
    endcase
  end
end

endmodule





