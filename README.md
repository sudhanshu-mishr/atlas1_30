# ATLAS-16 | SKY130 6x2 candidate

Engineering test project. Run the official shuttle flow and review its timing, precheck and licensing before submitting.

## How it works

ATLAS-16 computes the sum of K signed 4 by 4 outer products. Sixteen pipelined multipliers feed 32-bit accumulators. A flush cycle commits the last product. One additional prefetch cycle registers the first accumulator before quantization. A byte interface serializes the operands and results. It needs nine cycles per input pair of vectors including the internal send cycle. This limits useful throughput even though the core supports one outer product per clock. Optional ReLU precedes the arithmetic right shift and signed 8-bit saturation. Shift and saturation apply only when quantization is enabled.

## How to test

Select the project. Drive UIO bits 0 through 3 only. Hold reset low for at least two rising edges. Start with a slow clock. Pulse UIO2 for one edge at an idle command boundary. Wait up to 64 clocks for UIO6. UIO7 must stay low. The built-in test computes two identical products of [1,2,3,4] and [-1,-2,-3,-4] and checks all 16 results.

In normal operation hold UIO2 and UIO3 low. Send bytes on UI with UIO0 high, advancing only on a rising edge with UIO4 high. First send a little-endian header. Bits 8 through 0 give K from 1 through 256, bit 9 enables quantization, bit 10 enables ReLU and bits 15 through 11 select the shift. Then send K groups of four signed A bytes followed by four signed B bytes, lowest lane first. Invalid K produces done and fail. Reapplying reset discards partial commands.

Assert UIO1 to accept result bytes on UO on edges with UIO5 high. Read 16 row-major signed words, four bytes each, least significant first. UIO6 stays high on completion until a new command starts. For header 01 00 and payload 01 02 03 04 FF FE FD FC, expect first word FF FF FF FF and final word F0 FF FF FF.

## External hardware

A synchronous pattern generator or microcontroller with compatible IO levels and a shared clock. Keep the four status outputs free of external drivers.
