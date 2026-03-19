----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 13.10.2025 10:34:54
-- Design Name: 
-- Module Name: adc_fifo_write - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

-- module này để ghi data out từ adc vào fifo( fifo IP)
entity adc_fifo_write is
    Port (
          clk : in std_logic;
          reset : in std_logic;
          
          -- Từ module SPI Master
          adc_data_in : in std_logic_vector(11 downto 0);
          adc_data_valid : in std_logic;
          
          -- Tới IP Core FIFO
          fifo_full : in std_logic;
          fifo_wr_en : out std_logic;
          fifo_data_out : out std_logic_vector(11 downto 0) 
     );
end adc_fifo_write;

architecture Behavioral of adc_fifo_write is
       
begin
     fifo_wr_en <= '1' when adc_data_valid = '1' and fifo_full = '0' else '0';

    -- Dữ liệu được đưa ra cổng song song với tín hiệu ghi
    -- FIFO sẽ tự chốt (latch) dữ liệu này vào khi thấy cạnh lên của clock và wr_en = '1'.
    fifo_data_out <= adc_data_in;
end Behavioral;
