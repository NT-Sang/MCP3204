# MCP3204 - Giao tiếp ADC bằng SPI trên FPGA

## Giới thiệu

**MCP3204** là dự án Vivado dùng ngôn ngữ **VHDL** để điều khiển ADC ngoại vi MCP3204 qua giao tiếp SPI, lưu mẫu ADC vào FIFO và truyền dữ liệu UART về máy tính. Thiết kế chạy trên FPGA với clock hệ thống 100 MHz và sử dụng Xilinx IP Core FIFO.

Dự án phù hợp cho các bài thực hành:
- Giao tiếp SPI với ADC 12-bit
- Xử lý dữ liệu bằng máy trạng thái FPGA
- Lưu trữ dữ liệu bằng FIFO
- Truyền dữ liệu ADC qua UART

## Kiến trúc hệ thống

Luồng dữ liệu của thiết kế:

```text
MCP3204 (CH0)
      │ SPI: SCLK / CS / MOSI / MISO
      ▼
spi_adc_cmp3204
      │ 12-bit ADC data + data_valid
      ▼
adc_fifo_write ──► FIFO (fifo_generator_0) ──► fifo_read
                                                       │ 8-bit
                                                       ▼
                                                   uart_tx ──► TX
```

Mỗi giá trị ADC 12-bit được chia thành hai byte để truyền UART:
- **Byte cao:** 8 bit cao (`adc_data[11:4]`)
- **Byte thấp:** 4 bit thấp, được đưa vào dạng `0000 + adc_data[3:0]`

## Tính năng

- Giao tiếp SPI Mode 0 (`CPOL = 0`, `CPHA = 0`)
- Tốc độ SPI khoảng **1 MHz** từ clock hệ thống 100 MHz
- Đọc kênh đơn CH0 của MCP3204
- Dữ liệu ADC độ phân giải 12-bit
- Giải mã tín hiệu dữ liệu bằng bộ chuyển đổi máy trạng thái
- Đệm dữ liệu bằng FIFO Xilinx
- Xuất dữ liệu qua UART
- Có bộ tạo xung baud và testbench mô phỏng

## Các module chính

| Module | Mô tả |
|---|---|
| `spi_adc_cmp2304.vhd` | SPI Master điều khiển ADC, đọc 12 bit dữ liệu từ kênh CH0 |
| `adc_fifo_write.vhd` | Ghi dữ liệu ADC và tín hiệu `data_valid` vào FIFO |
| `fifo_read.vhd` | Đọc FIFO, chia mẫu 12-bit thành hai byte cho UART |
| `baud_gen_uart.vhd` | Tạo tick baud cho khối UART |
| `uart_tx.vhd` | Truyền byte dữ liệu ra chân UART TX |
| `top_test_fifo.vhd` | Module top, kết nối ADC, FIFO và UART |

### Giao tiếp SPI của MCP3204

Module SPI sử dụng chu kỳ SCLK khoảng 1 MHz và thực hiện:

1. Kéo `CS` thấp để bắt đầu phiên trao đổi.
2. Gửi lệnh CH0 single-ended:
   - `CMD_CH0 = 11000`
   - gồm bit Start, SGL/DIFF và 3 bit chọn kênh.
3. Chờ các chu kỳ xử lý và null bit của ADC.
4. Nhận 12 bit dữ liệu ADC từ MISO.
5. Kéo `CS` lên cao và phát xung `data_valid`.

## Cấu trúc thư mục

```text
.
├── spi_adc_mcp3204.xpr                  # Dự án Vivado
├── spi_adc_mcp3204.srcs/
│   ├── sources_1/new/                   # Các module VHDL và module top
│   ├── sim_1/new/                       # Testbench mô phỏng
│   ├── constrs_1/new/ganchan.xdc        # Ràng buộc chân FPGA
│   └── utils_1/                         # Cấu hình hỗ trợ
├── spi_adc_mcp3204.sim/                 # Kết quả mô phỏng
├── spi_adc_mcp3204.runs/                # Kết quả tổng hợp và triển khai
├── spi_adc_mcp3204.cache/               # Cache của Vivado
├── spi_adc_mcp3204.gen/                 # Tệp sinh ra
├── spi_adc_mcp3204.hw/                  # Thông tin phần cứng
└── spi_adc_mcp3204.ip_user_files/       # Tệp người dùng của IP Core
```

## Yêu cầu

- **AMD/Xilinx Vivado**
- Một FPGA tương thích pin và xung nhịp trong file `.xdc`
- ADC **MCP3204** hoặc thiết bị mô phỏng các tín hiệu MCP3204
- Máy thu UART hoặc cáp USB-UART để quan sát dữ liệu

## Mở và chạy dự án

1. Cài đặt Vivado.
2. Mở tệp:

   ```text
   spi_adc_mcp3204.xpr
   ```

3. Kiểm tra clock, chân MCU/ADC và chân UART trong:

   ```text
   spi_adc_mcp3204.srcs/constrs_1/new/ganchan.xdc
   ```

4. Chạy **Synthesis** và **Implementation**.
5. Nạp thiết kế lên FPGA.
6. Cung cấp reset và kích hoạt `start_conversion` để bắt đầu đọc ADC.
7. Theo dõi dữ liệu tại chân `tx` bằng máy thu UART hoặc terminal.

## Mô phỏng

Các testbench nằm trong:

```text
spi_adc_mcp3204.srcs/sim_1/new/
```

Testbench chính:

- `spi_adc_master_tb.vhd`
- `tesst.vhd`

Có thể chạy mô phỏng trong Vivado bằng các bước:

1. Chọn testbench trong thư mục `sim_1` làm Simulation Source.
2. Chạy `Run Behavioral Simulation`.
3. Quan sát `adc_sclk`, `adc_cs`, `adc_mosi`, `adc_miso`, `data_out` và `data_valid` trong waveform.

## Ghi chú

- Tên module source trong repository là `spi_adc_cmp2304.vhd`, trong khi entity bên trong là `spi_adc_cmp3204`; cần thống nhất tên khi tích hợp hoặc đặt tên lại.
- Dữ liệu ADC 12-bit được truyền UART dưới dạng hai byte để tránh mất thông tin.
- Nên kiểm tra baudrate UART, clock hệ thống và ràng buộc chân trên bo mạch thực tế trước khi triển khai.
