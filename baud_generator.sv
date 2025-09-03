module baud_generator #(
    //BAUD_DIV
    parameter int BAUD_RATE = 115200,
    parameter int FPGA_CLK_HZ = 20_000_000 
) (
    input logic clk, 
    input logic rst,
    output logic baud_tick //when active, then BAUD_DIV FPGA clock cycles have happened so we can read a new bit 
);
   localparam int BAUD_DIV = FPGA_CLK_HZ / BAUD_RATE; //number of FPGA clock cycles before UART has new bit to read
   logic [$clog2(BAUD_DIV)-1:0] cntr; //internal 8-bit wide register to count for BAUD_DIV cycles

   always_ff @(posedge clk) begin
      if(rst)begin
        cntr <= 0;
        baud_tick <= 0;
      end else if (cntr == BAUD_DIV-1)begin
        //this is the BAUD_DIVth clock edge, so a new bit is ready to read
        cntr <= 0;
        baud_tick <= 1; 
      end else begin
        //increment ;counter
        cntr <= cntr + 1; 
        baud_tick <= 0;
      end 
    
   end 
   

endmodule 
