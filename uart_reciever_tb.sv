module uart_receiver_tb;

  // Clock and reset
  logic clk = 0;
  logic rst;

  // UART line and outputs
  logic uart_rx;
  logic [7:0] byte_out;
  logic [7:0] uart_data = 8'hab;
  logic byte_valid_tb;

  // FPGA Clock generation: 50 ns period = 20 MHz
  always #25 clk = ~clk;

  // Instantiate the UART receiver
  uart_reciever #(
    .BAUD_RATE(115200)
  ) uut (
    .clk(clk),
    .rst(rst),
    .uart_rx(uart_rx),
    .byte_out(byte_out),
    .byte_valid(byte_valid_tb)
  );

  // Task to transmit one UART frame (start + 8 bits + stop)
  task send_uart_byte(input [7:0] data);
    int i;
    real bit_time = 1e9 / 115200;  // nanoseconds per bit
    // Start bit (LOW)
    uart_rx = 0;
    #(bit_time);

    // Data bits (LSB first)
    for (i = 0; i < 8; i++) begin
      uart_rx = data[i];
      #(bit_time);
    end

    // Stop bit (HIGH)
    uart_rx = 1;
  endtask

  // Test sequence
  initial begin
    $display("Starting UART receiver test...");

    // Initial states
    uart_rx = 1;  // Idle state
    rst = 1;
    #100;
    rst = 0;
  
    $display("Completed Reset...");
    // Wait some time and then send byte
    #1000;
    while(uart_data != 8'hFF) begin
      $display("SENDING BYTE...");
      send_uart_byte(uart_data);
      $display("BYTE SENT %t", $time);

      // Wait for byte_valid to go high
      wait (byte_valid_tb);
      $display("BYTE VALID");
      #50;  // Wait 1 more cycle for stability
      $display("Received byte: %h", byte_out);

      if (byte_out === uart_data)
        $display("Test PASSED!");
      else
        $display("Test FAILED!");
      
      rst = 1;
      #100;
      rst = 0;
      uart_data = uart_data + 1;
    
      // Wait some time and then send byte 0xB7
      #100;
    end
    $stop;
  end

endmodule

