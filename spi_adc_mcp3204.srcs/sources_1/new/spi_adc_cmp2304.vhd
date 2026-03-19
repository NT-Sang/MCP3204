----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- File: spi_adc_master.vhd
-- Description: SPI master giao tiếp với ADC (ví dụ MCP3204/MCP3202)
-- Clock hệ thống: 100 MHz
-- SPI mode: CPOL = 0, CPHA = 0
-- Tốc độ SPI: ~1 MHz
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity spi_adc_cmp3204 is
    Port (
        clk : in std_logic;                -- Clock hệ thống (100 MHz)
        reset : in std_logic;              -- Reset đồng bộ
        
        -- Điều khiển
        start_conversion : in std_logic;   -- Bắt đầu một lần chuyển đổi
        adc_busy : out std_logic;          -- ADC đang bận
        
        -- Dữ liệu ra
        data_out : out std_logic_vector(11 downto 0);  -- Dữ liệu ADC
        data_valid : out std_logic;        -- Xung báo dữ liệu hợp lệ
        
        -- Giao tiếp SPI với ADC
        adc_sclk : out std_logic;
        adc_cs   : out std_logic;
        adc_mosi : out std_logic;
        adc_miso : in std_logic
    );
end spi_adc_cmp3204;

architecture Behavioral of spi_adc_cmp3204 is

    --------------------------------------------------------------------------
    -- Hằng số và kiểu dữ liệu
    --------------------------------------------------------------------------
    constant CLK_DIVIDER_MAX : integer := 49; -- 100MHz / (2*(49+1)) = 1MHz
    constant CMD_CH0 : std_logic_vector(4 downto 0) := "11000"; -- Start + single-ended CH0

    type state_type is (S_IDLE, S_START_CMD, S_SHIFT_CMD, S_SAMPLE_DELAY, S_SHIFT_DATA, S_DONE,S_SAMPLE_DELAY_2);
    signal state_reg, state_next : state_type;

    --------------------------------------------------------------------------
    -- Tín hiệu nội bộ
    --------------------------------------------------------------------------
    signal clk_div_reg, clk_div_next : integer range 0 to CLK_DIVIDER_MAX := 0;
    signal sclk_reg, sclk_next : std_logic := '0';
    
    signal mosi_reg, mosi_next : std_logic_vector(4 downto 0) := (others => '0');
    signal miso_data_reg, miso_data_next : std_logic_vector(11 downto 0) := (others => '0');
    
    signal bit_count_reg, bit_count_next : integer range 0 to 12 := 0;

    signal adc_cs_reg, adc_cs_next : std_logic := '1';
    signal data_valid_reg, data_valid_next : std_logic := '0';

begin

    --------------------------------------------------------------------------
    -- Process tuần tự (cập nhật thanh ghi)
    --------------------------------------------------------------------------
    process(clk, reset)
    begin
        if reset = '1' then
            state_reg       <= S_IDLE;
            clk_div_reg     <= 0;
            sclk_reg        <= '0';
            mosi_reg        <= (others => '0');
            miso_data_reg   <= (others => '0');
            bit_count_reg   <= 0;
            adc_cs_reg      <= '1';
            data_valid_reg  <= '0';
        elsif rising_edge(clk) then
            state_reg       <= state_next;
            clk_div_reg     <= clk_div_next;
            sclk_reg        <= sclk_next;
            mosi_reg        <= mosi_next;
            miso_data_reg   <= miso_data_next;
            bit_count_reg   <= bit_count_next;
            adc_cs_reg      <= adc_cs_next;
            data_valid_reg  <= data_valid_next;
        end if;
    end process;

    --------------------------------------------------------------------------
    -- Process tổ hợp (FSM logic)
    --------------------------------------------------------------------------
    process(state_reg, start_conversion, clk_div_reg, sclk_reg,
            bit_count_reg, miso_data_reg, adc_miso, mosi_reg)
    begin
        ----------------------------------------------------------------------
        -- Giá trị mặc định
        ----------------------------------------------------------------------
        state_next       <= state_reg;
        clk_div_next     <= clk_div_reg;
        sclk_next        <= sclk_reg;
        bit_count_next   <= bit_count_reg;
        mosi_next        <= mosi_reg;
        miso_data_next   <= miso_data_reg;
        adc_cs_next      <= '1';
        data_valid_next  <= '0';

        ----------------------------------------------------------------------
        -- Tạo clock SPI (1MHz)
        ----------------------------------------------------------------------
        if clk_div_reg = CLK_DIVIDER_MAX then
            clk_div_next <= 0;
            sclk_next <= not sclk_reg;
        else
            clk_div_next <= clk_div_reg + 1;
        end if;

        ----------------------------------------------------------------------
        -- Máy trạng thái
        ----------------------------------------------------------------------
        case state_reg is

            -- Chờ bắt đầu
            when S_IDLE =>
                adc_cs_next <= '1';
                sclk_next <= '0';
                if start_conversion = '1' then
                    mosi_next <= CMD_CH0;
                    bit_count_next <= 4;
                    state_next <= S_START_CMD;
                end if;

            -- Bắt đầu gửi lệnh
            when S_START_CMD =>
                adc_cs_next <= '0';
                -- gửi bit đầu tiên
                if clk_div_reg = CLK_DIVIDER_MAX and sclk_reg = '1' then
                    state_next <= S_SHIFT_CMD;
                end if;

            -- Dịch 5 bit lệnh
            when S_SHIFT_CMD =>
                adc_cs_next <= '0';
                if clk_div_reg = CLK_DIVIDER_MAX and sclk_reg = '1' then
                    if bit_count_reg = 0 then
                        state_next <= S_SAMPLE_DELAY; -- Gửi xong lệnh
                    else
                        bit_count_next <= bit_count_reg - 1;
                    end if;
                end if;

            -- (SỬA ĐỔI) Chờ chu kỳ đầu tiên (Null bit)
            when S_SAMPLE_DELAY =>
                adc_cs_next <= '0';
                if clk_div_reg = CLK_DIVIDER_MAX and sclk_reg = '1' then
                    state_next <= S_SAMPLE_DELAY_2; -- Chuyển sang chờ chu kỳ thứ 2
                end if;

            -- (SỬA ĐỔI) Chờ chu kỳ thứ hai
            when S_SAMPLE_DELAY_2 =>
                adc_cs_next <= '0';
                if clk_div_reg = CLK_DIVIDER_MAX and sclk_reg = '1' then
                    bit_count_next <= 11;
                    state_next     <= S_SHIFT_DATA;
                end if;

            -- Nhận 12 bit dữ liệu
            when S_SHIFT_DATA =>
                adc_cs_next <= '0';
                -- đọc ở cạnh lên SCLK
                if clk_div_reg = 0 and sclk_reg = '0' then
                    miso_data_next <= miso_data_reg(10 downto 0) & adc_miso;
                end if;
                -- giảm đếm ở cạnh xuống
                if clk_div_reg = CLK_DIVIDER_MAX and sclk_reg = '1' then
                    if bit_count_reg = 0 then
                        state_next <= S_DONE;
                    else
                        bit_count_next <= bit_count_reg - 1;
                    end if;
                end if;

            -- Hoàn thành
            when S_DONE =>
                adc_cs_next <= '1';
                data_valid_next <= '1';
                state_next <= S_IDLE;

        end case;
    end process;

    --------------------------------------------------------------------------
    -- Gán đầu ra
    --------------------------------------------------------------------------
    adc_sclk <= sclk_reg when state_reg /= S_IDLE else '0';
    adc_cs   <= adc_cs_reg;
     
    adc_mosi <= mosi_reg(bit_count_reg) when (state_reg = S_START_CMD or state_reg = S_SHIFT_CMD) else '0';

    data_out   <= miso_data_reg;
    data_valid <= data_valid_reg;
    adc_busy   <= '1' when state_reg /= S_IDLE else '0';

end Behavioral;
