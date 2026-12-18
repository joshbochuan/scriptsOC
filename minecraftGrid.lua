local component = require("component")
local gpu = component.gpu

gpu.allocateBuffer()

gpu.setBackground(0xC6C6C6)
gpu.fill(1, 1, 24*2, 24, " ")

gpu.setBackground(0x373737)
gpu.fill(5, 5, 17*2, 17, " ")

gpu.setBackground(0xFFFFFF)
gpu.fill(6, 6, 17*2, 17, " ")

gpu.setBackground(0x8B8B8B)
gpu.fill(6, 6, 16, 16, " ")