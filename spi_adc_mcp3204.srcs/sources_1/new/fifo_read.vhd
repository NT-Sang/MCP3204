----------------------------------------------------------------------------------

-- Company: 

-- Engineer: 

-- 

-- Create Date: 07.10.2025 11:58:04

-- Design Name: 

-- Module Name: fifo_read - Behavioral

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


-- đọc data từ fifo ip và truyền vào uart 
entity fifo_read is
Port (
    clk : in std_logic ;
    reset : in std_logic ;
    empty : in std_logic ;
    din : in std_logic_vector (11 downto 0);
    dout : out std_logic_vector ( 7 downto 0);-- data vao uart
    
    rd_en : out std_logic;
    uart_busy : in std_logic;-- kết nối tx_done_tick = 1 là tryền xong 1 byte , bắt đầu truyền byte khác
    data_valid : out std_logic -- kết nối với tx_start = 1 bắt đầu truyền 
     );
end fifo_read;

architecture Behavioral of fifo_read is
    type state_type is (IDLE, READ_WAIT, LATCH_DATA, WAIT_UART, SEND_HIGH, WAIT_LOW_BYTE, SEND_LOW, WAIT_DONE);
    signal state_reg, state_next : state_type;
    signal dout_reg, dout_next : std_logic_vector (7 downto 0) ;
    signal rd_en_reg, rd_en_next : std_logic  ;
    signal data_valid_reg, data_valid_next : std_logic; 
    signal adc_data_reg, adc_data_next : std_logic_vector(11 downto 0);

begin
    --====================== Sequential process ======================
    process(clk, reset)
    begin
        if reset = '1' then
            state_reg <= IDLE;
            dout_reg <= (others => '0');
            rd_en_reg <= '0';
            data_valid_reg <= '0';
            adc_data_reg <= (others => '0');
        elsif rising_edge(clk) then
            state_reg <= state_next;
            dout_reg <= dout_next;
            rd_en_reg <= rd_en_next;
            data_valid_reg <= data_valid_next;
            adc_data_reg <= adc_data_next;
        end if;
    end process;
    --====================== Combinational process ======================

    process(state_reg, empty, din, adc_data_reg, uart_busy,
            rd_en_reg, dout_reg, data_valid_reg)
    begin
        -- Mặc định giữ giá trị cũ
        state_next <= state_reg;
        rd_en_next <=rd_en_reg ;
        dout_next <= dout_reg;
        data_valid_next <= data_valid_reg;
        adc_data_next <= adc_data_reg;
            case state_reg is
            -- IDLE: chờ UART rảnh và FIFO có dữ liệu
            when IDLE =>
            rd_en_next <= '0';
            data_valid_next <= '0';
                if (empty = '0') then
                    rd_en_next <= '1';       -- Bước 1: Yêu cầu đọc
                    state_next <= READ_WAIT; -- Chuyển sang chờ
                end if;
            when READ_WAIT =>
                rd_en_next <= '0';         -- Bước 2: Tắt yêu cầu đọc và chờ 1 chu kỳ
                state_next <= LATCH_DATA;
            when LATCH_DATA =>
                adc_data_next <= din;      -- Bước 3: Bây giờ mới đọc 'din'
                state_next    <= WAIT_UART;
            when WAIT_UART =>
                if uart_busy = '0' then
                    state_next <= SEND_HIGH;
                end if;
            -- SEND_HIGH: gửi byte cao (bit 11 downto 4)
            when SEND_HIGH =>
                data_valid_next <= '1'; -- Tạo xung bắt đầu truyền
                dout_next <= adc_data_reg(11 downto 4);
                state_next <= WAIT_LOW_BYTE; -- Chuyển trạng thái ngay để data_valid chỉ là 1 xung
            -- WAIT_LOW_BYTE: Chờ UART bận rồi rảnh trở lại
             when WAIT_LOW_BYTE =>
                 data_valid_next <= '0';
                    if uart_busy = '0' then -- Chờ UART truyền xong byte cao
                         state_next <= SEND_LOW;
                     end if;
            -- SEND_LOW: gửi byte thấp (bit 3 downto 0)
            -- SEND_LOW: Gửi byte thấp
             when SEND_LOW =>
                 data_valid_next <= '1';
                 dout_next <= "0000" & adc_data_reg(3 downto 0);
                 state_next <= WAIT_DONE;
             -- WAIT_DONE: Chờ UART truyền xong byte thấp
            when WAIT_DONE =>
                data_valid_next <= '0';
                if uart_busy = '0' then
                    state_next <= IDLE;
                end if;
        end case;
    end process;



    --====================== Output mapping ======================

    dout        <= dout_reg;

    rd_en       <= rd_en_reg;

    data_valid  <= data_valid_reg;



end Behavioral;