import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge

@cocotb.test()
async def bist(dut):
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    cocotb.start_soon(Clock(dut.clk, 20, unit="ns").start())
    for _ in range(5):
        await FallingEdge(dut.clk)
    dut.rst_n.value = 1
    dut.uio_in.value = 4
    await FallingEdge(dut.clk)
    dut.uio_in.value = 0
    for _ in range(64):
        await FallingEdge(dut.clk)
        if int(dut.uio_out.value) & 64:
            assert int(dut.uio_out.value) == 0x50
            assert int(dut.uio_oe.value) == 0xf0
            return
    raise AssertionError("Self-test timeout")
