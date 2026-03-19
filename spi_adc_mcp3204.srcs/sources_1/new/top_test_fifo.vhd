----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 13.10.2025 13:51:22
-- Design Name: 
-- Module Name: top_test_fifo - Behavioral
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

entity top_test_fifo is
generic(
    DBIT : integer := 8;
    SB_TICK: integer := 16
    );
 Port (
    clk : in std_logic;                
        reset : in std_logic;
        start_conversion : in std_logic;  
        adc_busy : out std_logic;    
        adc_sclk : out std_logic;
        adc_cs   : out std_logic;
        adc_mosi : out std_logic;
        adc_miso : in std_logic;
          
        srst : in std_logic;
    
   
    tx : out std_logic
   
  );
end top_test_fifo;

architecture Behavioral of top_test_fifo is
    signal data_in_fifo: std_logic_vector(11 downto 0);
    signal data_valid_fifo: std_logic ;
    signal wr_en_fifo :std_logic;
    signal fifo_data : std_logic_vector(11 downto 0) ;
    signal full_fifo : std_logic ;
    
    signal s_tick : std_logic ;
    signal start: std_logic;
    signal tx_busy_out : std_logic ;
    signal dinUart: std_logic_vector ( 7 downto 0);
    
    signal rd_en_fifo : std_logic ;
    signal data_fifo_w :std_logic_vector (11 downto 0);
    signal empty_fifo : std_logic ;
    -- IP FIFO
component fifo_generator_0 is
    port (
    clk : in std_logic;
    srst : in std_logic;
    -- FIFO_WRITE
    full : out std_logic;
    din : in std_logic_vector (11 downto 0);
    wr_en : in std_logic;
    -- FIFO_READ
    empty : out std_logic;
    dout : out std_logic_vector (11 downto 0);
    rd_en : in std_logic 
    );  
end component;
begin
    U1_adc: entity work.spi_adc_cmp3204
    
        Port map (
        clk => clk,
        reset => reset,
        start_conversion =>start_conversion,
        adc_busy => adc_busy,
        data_out =>data_in_fifo,
        data_valid => data_valid_fifo,
        
        -- Giao tiếp SPI với ADC
        adc_sclk => adc_sclk,
        adc_cs   => adc_cs,
        adc_mosi  => adc_mosi,
        adc_miso  =>adc_miso 
    );
    U2_fifo_write : entity work.adc_fifo_write
    port map (
        clk => clk,
        reset => reset,
          
          adc_data_in =>data_in_fifo,
          adc_data_valid => data_valid_fifo,
          
          -- Tới IP Core FIFO
          fifo_full=> full_fifo,
          fifo_wr_en => wr_en_fifo,
          fifo_data_out => fifo_data
    );
    U3_FIFO: fifo_generator_0
        port map (
            clk => clk,
            srst => reset,
            wr_en => wr_en_fifo,
            rd_en => rd_en_fifo,
            din =>  fifo_data,
            dout => data_fifo_w,
            full => full_fifo,
            empty => empty_fifo
        ); 
    U4_fifo_read: entity work.fifo_read
    Port map (
        clk=> clk,
        reset => reset,
        empty => empty_fifo,
        din => data_fifo_w,
        dout => dinUart,-- data vao uart
        rd_en => rd_en_fifo,
        uart_busy =>tx_busy_out,-- kết nối tx_done_tick = 1 là tryền xong 1 byte , bắt đầu truyền byte khác
        data_valid => start -- kết nối với tx_start = 1 bắt đầu truyền 
     );    
    
  U5_baud_gen : entity work.baud_gen_uart
    Port map ( 
       clk=> clk,
       reset => reset,
        tick => s_tick
 );
    
    U6_uart_tx : entity work.uart_tx
        generic map(
    DBIT => DBIT,
    SB_TICK=> SB_TICK
    )
  Port map(
    clk=> clk,
    reset => reset,
    tx_start => start,
    s_tick => s_tick,
    din_uart => dinUart,
    tx_busy_out=> tx_busy_out , 
    tx => tx
  );
  
end Behavioral;
