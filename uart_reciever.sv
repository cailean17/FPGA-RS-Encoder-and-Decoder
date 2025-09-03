module uart_reciever #(
  parameter BAUD_RATE = 9600
) (
  input logic clk,
  input logic rst,
  input logic uart_rx, //Recieve Line for UART 
  output logic [7:0] byte_out, //output line for 8 bits - 1 byte of information
  output logic byte_valid //active when 8-bits have been read
);

  //UART sample flag
  logic baud_tick;

  //UART Buffer
  logic buffer_full;
  logic buffer_write_complete; 
  logic buffer_write_ready = 0; 
  logic [7:0] byte_to_store;


  typedef enum logic [1:0] {
      IDLE,
      DATA,
      STOP
  } state_t;

  state_t state;
  logic [2:0] bit_count;

  //internal signal for uart_rx sync with FPGA clock
  logic rx_sync1, rx_sync2;
    
  baud_generator #(
    .BAUD_RATE(BAUD_RATE),
    .FPGA_CLK_HZ(20_000_000)
  ) bdg (
    .clk(clk),
    .rst(rst),
    .baud_tick(baud_tick)
  );

   uart_buffer #(
    .BUFFER_BYTE_SIZE(255)
   ) buffer (
    .clk(clk),
    .rst(rst),
    .byte_in(byte_to_store),
    .buffer_write_ready(buffer_write_ready),
    .buffer_full(buffer_full),
    .buffer_write_complete(buffer_write_complete)
  );

  always_ff @(posedge clk or posedge rst) begin
    if(rst) begin
      rx_sync1 <= 1'b1; //ACTIVE LOW
      rx_sync2 <= 1'b1;
    end else begin
      //two flip flops for clock syncing and reduction of metastability 
      rx_sync1 <= uart_rx;
      rx_sync2 <= rx_sync1; 
    end
  end
  always_ff @(posedge clk or posedge rst) begin
    if(rst)begin
      byte_out <= 8'b0;
      bit_count <= 0; 
      byte_valid <= 0; 
      state <= IDLE;
    end else begin
      if (baud_tick && ~byte_valid) begin
        buffer_write_ready <= 0; 
        case (state)
          IDLE: begin
            if (~rx_sync2) begin
              //ACTIVE LOW START BIT
              state <= DATA; 
              bit_count <= 0; 
            end 
          end

          DATA: begin
              byte_out[bit_count] <= rx_sync2;
              if(bit_count == 7) begin
                state <= STOP; 
              end
              bit_count <= bit_count+1;
            end

          STOP: begin
            if(rx_sync2) begin
              //HIGH bit means end of 8-bit
              //mark valid byte
              bit_count <= 0; 
              byte_valid <= 1; 
              buffer_write_ready <= 1;
              byte_to_store <= byte_out;
              state <= IDLE;
            end
          end
        endcase 
      end else if (byte_valid && ~buffer_write_complete) begin
          //WRITE TO BUFFER
          buffer_write_ready <= 1;
          byte_to_store <= byte_out; 
      end else if (byte_valid && buffer_write_complete) begin
          buffer_write_ready <= 0; 
          byte_out <= 8'b0;
          bit_count <= 0; 
          byte_valid <= 0; 
          state <= IDLE;
      end
    end
  end

endmodule 



