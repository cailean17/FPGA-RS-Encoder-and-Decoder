module baud_generator_tb;
    logic clk = 0; 
    logic rst = 1; 
    logic baud_tick;
    int tick_count = 0; 

    baud_generator #(
      .BAUD_RATE(9600),
      .FPGA_CLK_HZ(20_000_000)
    ) uut (
      .clk(clk),
      .rst(rst),
      .baud_tick(baud_tick)
    );

    always #25 clk = ~clk; //50ns - 20 Mhz clock generator
    initial begin
      $display ("Time (ns)\tbaud_tick");

      //Let reset be high for a few clock cycles
      #100; 
      //Reset off
      rst = 0; 

      //Test
      while(tick_count < 5) begin
          @(posedge clk);
          #1;
          if(baud_tick) begin
            $display ("%0t\t\t1", $time);
            tick_count++;
            rst = 1;
          end else begin 
            rst = 0;
          end
      end 
    end

endmodule 
