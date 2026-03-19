----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 07.10.2025 21:18:00
-- Design Name: 
-- Module Name: baud_gen_uart - Behavioral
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

entity baud_gen_uart is
    
 Port ( 
        clk : in std_logic ;--100Mhz 
        reset : in std_logic ;
        tick : out std_logic 
 );
end baud_gen_uart;

architecture Behavioral of baud_gen_uart is
     constant N : integer := 14;
     constant dvsr : unsigned (N-1 downto 0):= TO_UNSIGNED (53,N);
     signal r_reg, r_next : unsigned ( N-1 downto 0):= (others =>'0') ;
     signal tick_reg: std_logic ;
begin
    process(clk, reset)
    begin
        if (reset ='1' ) then
            r_reg <= (others=>'0');
            tick_reg <= '0';
        elsif rising_edge (clk) then
            r_reg <=r_next; 
            tick_reg <= '0';
            if( r_reg = dvsr) then
               tick_reg <= '1' ; 
            end if; 
              
        end if;
    end process;
    r_next <= (others =>'0') when( r_reg = dvsr) else r_reg +1 ;
    tick <= tick_reg;
end Behavioral;
