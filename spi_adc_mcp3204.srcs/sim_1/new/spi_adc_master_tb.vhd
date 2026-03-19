----------------------------------------------------------------------------------
-- Testbench hoàn chỉnh cho hệ thống ADC -> FIFO -> UART
-- Mục tiêu:
-- 1. Ghi một giá trị ADC (12-bit) vào FIFO.
-- 2. Hệ thống tự động đọc giá trị này, chia thành 2 byte và gửi qua UART.
-- 3. Testbench sẽ nhận 2 byte này, ghép lại và kiểm tra với giá trị gốc.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use std.env.all;

entity tb_top_test_fifo is
end tb_top_test_fifo;

architecture sim of tb_top_test_fifo is

    -- (SỬA LỖI 1) Component phải khớp với entity của top_test_fifo
    component top_test_fifo
        generic(
            DBIT    : integer := 8;
            SB_TICK : integer := 16
        );
        Port (
            clk              : in  std_logic;
            reset            : in  std_logic;
            start_conversion : in  std_logic;
            adc_busy         : out std_logic;
            adc_sclk         : out std_logic;
            adc_cs           : out std_logic;
            adc_mosi         : out std_logic;
            srst : in std_logic;
            adc_miso         : in  std_logic;
            tx               : out std_logic
        );
    end component;

    --------------------------------------------------------------------------
    -- Tín hiệu mô phỏng
    --------------------------------------------------------------------------
    -- Các hằng số cho bộ nhận UART
    constant CLK_PERIOD      : time := 10 ns; -- 100 MHz
    constant BAUD_RATE       : integer := 115200;
    constant BAUD_PERIOD     : time := 1 sec / BAUD_RATE;

    -- Tín hiệu kết nối với DUT
    signal clk              : std_logic := '0';
    signal reset            : std_logic := '0';
    signal start_conversion : std_logic := '0';
    signal adc_busy         : std_logic;
    signal adc_sclk         : std_logic;
    signal adc_cs           : std_logic;
    signal adc_mosi         : std_logic;
    signal adc_miso         : std_logic := '0';
    signal tx               : std_logic;

    -- Tín hiệu cho bộ mô phỏng ADC
    constant FAKE_ADC_DATA  : std_logic_vector(11 downto 0) := "101010111100"; -- 0xABC
    signal bit_index        : integer range 0 to 11 := 11;

begin

    clk <= not clk after CLK_PERIOD / 2;

    --------------------------------------------------------------------------
    -- Gắn DUT (đã sửa port map)
    --------------------------------------------------------------------------
    DUT: top_test_fifo
        -- Không cần generic map ở đây vì chúng ta đang dùng giá trị mặc định
        port map (
            clk              => clk,
            reset            => reset, -- Kết nối reset đúng
            start_conversion => start_conversion,
            adc_busy         => adc_busy,
            adc_sclk         => adc_sclk,
            adc_cs           => adc_cs,
            adc_mosi         => adc_mosi,
            adc_miso         => adc_miso,
            srst => '0',
            tx               => tx
        );

    --------------------------------------------------------------------------
    -- Mô phỏng ADC (SỬA LỖI 2) Sửa lại timing
    --------------------------------------------------------------------------
    adc_emulator : process(adc_sclk, adc_cs)
        variable sclk_edge_counter : integer := 0;
    begin
        if adc_cs = '1' then
            sclk_edge_counter := 0;
            bit_index <= 11;
            adc_miso  <= 'Z';
        elsif falling_edge(adc_sclk) then
            -- Chờ 7 chu kỳ (5 lệnh + 2 null) theo thiết kế
            if sclk_edge_counter < 7 then
                sclk_edge_counter := sclk_edge_counter + 1;
                adc_miso <= '0';
            else
                if bit_index >= 0 then
                    adc_miso <= FAKE_ADC_DATA(bit_index);
                    bit_index <= bit_index - 1;
                else
                    adc_miso <= '0';
                end if;
            end if;
        end if;
    end process;

    --------------------------------------------------------------------------
    -- Kịch bản mô phỏng và BỘ NHẬN UART (SỬA LỖI 3)
    --------------------------------------------------------------------------
    stim_proc : process
        variable byte_high, byte_low : std_logic_vector(7 downto 0);
        variable received_data : std_logic_vector(11 downto 0);
    begin
        -- 1. Reset hệ thống
        report ">> batdaumophong...";
        reset <= '1'; wait for 100 ns; reset <= '0'; wait for 100 ns;

        -- 2. Bắt đầu chuyển đổi ADC
        report ">> batdauguiadc,hethongtughivaguilai...";
        start_conversion <= '1'; wait for 20 ns; start_conversion <= '0';
        
        -- 3. CHỜ VÀ NHẬN BYTE CAO (HIGH BYTE) TỪ UART
        report ">> dangchonhanbytecao...";
        wait until tx = '0'; -- Đợi start bit
        wait for BAUD_PERIOD * 1.5; -- Tới giữa bit dữ liệu đầu tiên (LSB)
        for i in 0 to 7 loop
            byte_high(i) := tx;
            wait for BAUD_PERIOD;
        end loop;
        

        -- 4. CHỜ VÀ NHẬN BYTE THẤP (LOW BYTE) TỪ UART
        report ">> dangchonahnbytethap...";
        wait until tx = '0'; -- Đợi start bit của byte thứ hai
        wait for BAUD_PERIOD * 1.5;
        for i in 0 to 7 loop
            byte_low(i) := tx;
            wait for BAUD_PERIOD;
        end loop;
        
        
        -- 5. GHÉP DỮ LIỆU VÀ KIỂM TRA
        -- Dữ liệu 12-bit = 8 bit của byte_high + 4 bit thấp của byte_low
        received_data := byte_high & byte_low(3 downto 0);
   
   
        
      
    end process;

end sim;