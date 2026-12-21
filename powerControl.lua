local component = require("component")
local event = require("event")
local sides = require("sides")
local gpu = component.gpu
local batteryWired = component.gt_machine
local batteryWireless = component.gt_machine
local RSWiredCharge = component.redstone
local RSWirelessCharge = component.redstone
local sideRSWiredCharge = sides.north
local sideRSWirelessCharge = sides.south

local globalBuffer
local globalBufferOffsetX = 60
local lightningOnBuffer
local lightningOffBuffer
local lightningAnimationTick = 1

local eventName = ""
local eventX = 0
local eventY = 0

local wirelessLowerBound = 1e14
local wirelessUpperBound = 1e16
local wiredLowerBound = 1e14
local wiredUpperBound = 1e16

local wiredCharging = false
local wirelessCharging = false

local wiredBatteryEU = 0
local wirelessBatteryEU = 0
local wirelessNetworkEU = 0

local EUSlider = {
    points = {
        "0", "2.5e12", "5e12", "7.5e12",
        "1e13", "2.5e13", "4e13", "5.5e13", "7e13", "8.5e13",
        "1e14", "2.5e14", "4e14", "5.5e14", "7e14", "8.5e14",
        "1e15", "2.5e15", "4e15", "5.5e15", "7e15", "8.5e15",
        "1e16", "2.5e16", "4e16", "5.5e16", "7e16", "8.5e16",
        "1e17", "2.5e17", "4e17", "5.5e17", "7e17", "8.5e17",
        "1e18", "2.5e18", "4e18", "5.5e18", "7e18", "8.5e18",
        "9.2e18"
    },
    barLens = {
        4, 2,
        4, 2, 2,
        4, 2, 2,
        4, 2, 2,
        4, 2, 2,
        4, 2, 2,
        4, 2, 2,
        4
    }
}
EUSlider.__index = EUSlider

function EUSlider:Match(value)
    local left, right = 1, #self.points
    while left <= right do
        local center = left + math.floor((right - left) / 2)
        if math.tointeger(self.points[center]) == value then return center
        elseif math.tointeger(self.points[center]) < value then left = center + 1
        else right = center - 1 end
    end
end

function EUSlider:UpdateBuffer(primary, secondary)
    gpu.setActiveBuffer(self.buffer)

    gpu.setBackground(0xC6C6C6)
    gpu.fill(1, 1, 8, 43, " ")
    gpu.setForeground(0x373737)
    for i = 1, 21 do
        local s = self.points[2*i-1]
        gpu.set(2, 44-2*i, string.rep(" ", 6-#s) .. s)
    end
    gpu.setForeground(0xFFFFFF)

    gpu.setBackground(0x373737)
    gpu.fill(9, 1, 12, 42, " ")

    gpu.setBackground(0xFFFFFF)
    gpu.fill(11, 2, 12, 42, " ")

    gpu.setBackground(0x8B8B8B)
    gpu.fill(11, 2, 10, 41, " ")
    gpu.set(9, 43, "  ")
    gpu.set(21, 1, "  ")

    local tickPrimary = self:Match(primary)
    local tickSecondary = self:Match(secondary)

    gpu.setBackground(0xDDC01D)
    gpu.fill(11, 2+(41-tickPrimary), 10, tickPrimary, " ")

    if (tickSecondary > tickPrimary) then
        gpu.setBackground(0xDEDEDE)
        gpu.fill(11, 2+(41-tickSecondary), 10, tickSecondary-tickPrimary, " ")
    end

    local firstColor = 0xB3970E
    local secondColor = 0xB3B3B3
    local blankColor = 0x666666
    local barColor = firstColor
    gpu.setBackground(barColor)
    for i = 1, 21 do
        if (2*i-1 > tickPrimary and barColor == firstColor) then
            barColor = secondColor
            gpu.setBackground(barColor)
        end
        if (2*i-1 > tickSecondary and barColor == secondColor) then
            barColor = blankColor
            gpu.setBackground(barColor)
        end
        local s = string.rep(" ", self.barLens[i])
        gpu.set(11, 44-2*i, s)
    end

    -- lower bound slider
    gpu.setBackground(0xDB1C60)
    gpu.set(9, 43 - self.sliderLower, "            ")
    if self.sliderLower > 1 then 
        gpu.setBackground(0x3B071A)
        gpu.set(11, 44 - self.sliderLower, "          ")
    end

    -- upper bound slider
    gpu.setBackground(0x00BBD3)
    gpu.set(9, 43 - self.sliderUpper, "            ")
    if self.sliderUpper > 1 and self.sliderUpper-self.sliderLower >= 2 then
        gpu.setBackground(0x00292E)
        gpu.set(11, 44 - self.sliderUpper, "          ")
    end

    gpu.setActiveBuffer(0)
    gpu.bitblt(globalBuffer, self.x, self.y, 22, 43, self.buffer)
end

function EUSlider:Update(primary, secondary)
    -- detect input
    if eventName == "touch" and 8 <= eventX-globalBufferOffsetX-self.x and eventX-globalBufferOffsetX-self.x <= 19 then
        if (eventY - self.y == 42 - self.sliderUpper) then
            self.lowerHeld = false
            self.upperHeld = true
        elseif (eventY - self.y == 42 - self.sliderLower) then
            self.lowerHeld = true
            self.upperHeld = false
        end
    end
    if eventName == "drag" then 
        if self.lowerHeld then
            self.sliderLower = 42 - eventY + self.y
            if self.sliderLower < 1 then self.sliderLower = 1 end
            if self.sliderLower > 41 then self.sliderLower = 41 end
            self.sliderUpper = math.max(self.sliderLower, self.sliderUpper)
        elseif self.upperHeld then
            self.sliderUpper = 42 - eventY + self.y
            if self.sliderUpper < 1 then self.sliderUpper = 1 end
            if self.sliderUpper > 41 then self.sliderUpper = 41 end
            self.sliderLower = math.min(self.sliderLower, self.sliderUpper)
        end
    end
    if eventName == "drop" then
        self.lowerHeld = false
        self.upperHeld = false
    end

    -- update visual
    self:UpdateBuffer(primary, secondary)
end

function EUSlider:new(x, y)
    local instance = setmetatable({}, self)
    instance.x = x
    instance.y = y
    instance.buffer = gpu.allocateBuffer(22, 43)

    instance.sliderLower = 11 -- 1e14
    instance.sliderUpper = 23 -- 1e16
    instance.lowerHeld = false
    instance.upperHeld = false

    instance:UpdateBuffer(0, 0)
    return instance
end

local function initBuffer()
    globalBuffer = gpu.allocateBuffer(100, 50)
    gpu.setActiveBuffer(globalBuffer)
    gpu.setBackground(0x000000)
    gpu.fill(1, 1, 100, 50, " ")

    gpu.setBackground(0xC6C6C6)
    gpu.fill(5, 3, 92, 46, " ")

    gpu.setBackground(0xFFFFFF)
    gpu.fill(5, 2, 90, 2, " ")
    gpu.fill(3, 3, 4, 45, " ")
    gpu.set(7, 4, "  ")

    gpu.setBackground(0x555555)
    gpu.fill(95, 4, 4, 45, " ")
    gpu.fill(7, 48, 90, 2, " ")
    gpu.set(93, 47, "  ")

    gpu.setBackground(0xC6C6C6)
    gpu.setForeground(0x373737)
    gpu.set(35, 4, "有線電網儲電量")
    gpu.set(79, 4, "無線電網儲電量")
    gpu.set(10, 17, "有線電網充電狀態")
    gpu.set(54, 17, "無線電網充電狀態")
    gpu.setForeground(0xFFFFFF)

    lightningOnBuffer = gpu.allocateBuffer(14, 12)
    gpu.setActiveBuffer(lightningOnBuffer)
    
    gpu.setBackground(0xC6C6C6)
    gpu.fill(1, 1, 14, 12, " ")

    gpu.setBackground(0xDDC01D)
    gpu.set(5, 1, "  ")
    gpu.fill(3, 2, 4, 3, " ")
    gpu.fill(1, 4, 4, 2, " ")
    gpu.fill(1, 6, 12, 2, " ")
    gpu.fill(9, 8, 4, 2, " ")
    gpu.fill(7, 9, 4, 3, " ")
    gpu.set(7, 12, "  ")

    gpu.setBackground(0xB3970E)
    gpu.fill(7, 1, 2, 4, " ")
    gpu.set(5, 5, "  ")
    gpu.fill(13, 6, 2, 4, " ")
    gpu.fill(11, 10, 2, 2, " ")
    gpu.set(9, 12, "  ")

    lightningOffBuffer = gpu.allocateBuffer(14, 12)
    gpu.setActiveBuffer(lightningOffBuffer)

    gpu.setBackground(0xC6C6C6)
    gpu.fill(1, 1, 14, 12, " ")
    
    gpu.setBackground(0x8B8B8B)
    gpu.set(5, 1, "  ")
    gpu.fill(3, 2, 4, 3, " ")
    gpu.fill(1, 4, 4, 2, " ")
    gpu.fill(1, 6, 12, 2, " ")
    gpu.fill(9, 8, 4, 2, " ")
    gpu.fill(7, 9, 4, 3, " ")
    gpu.set(7, 12, "  ")

    gpu.setBackground(0x666666)
    gpu.fill(7, 1, 2, 4, " ")
    gpu.set(5, 5, "  ")
    gpu.fill(13, 6, 2, 4, " ")
    gpu.fill(11, 10, 2, 2, " ")
    gpu.set(9, 12, "  ")

    gpu.setActiveBuffer(0)
end

local function UpdateStats()
    wiredBatteryEU = batteryWired.getEUStored()
    wirelessBatteryEU = batteryWireless.getEUStored()

    local table = batteryWireless.getSensorInformation()
    local str = table[23]:sub(62):gsub(",", "")
    wirelessNetworkEU = assert(tonumber(str))
end

local wiredSlider
local wirelessSlider

local function UpdateGlobalBuffer()
    lightningAnimationTick = lightningAnimationTick + 1
    if lightningAnimationTick > 3 then lightningAnimationTick = 1 end
    
    gpu.setActiveBuffer(globalBuffer)

    if wiredCharging then
        gpu.bitblt(globalBuffer, 11, 20, 14, 12, lightningOnBuffer)
        for i = 1, 3 do 
            if (i == lightningAnimationTick) then 
                gpu.setBackground(0xDDC01D)
            else
                gpu.setBackground(0xB3970E)
            end
            gpu.set(9 + 4*i, 34, "  ")
        end
    else
        gpu.bitblt(globalBuffer, 11, 20, 14, 12, lightningOffBuffer)
        if (lightningAnimationTick == 1) then
            gpu.setBackground(0x8B8B8B)
        else
            gpu.setBackground(0x666666)
        end
        for i = 1, 3 do 
            gpu.set(9 + 4*i, 34, "  ")
        end
    end

    if wirelessCharging then
        gpu.bitblt(globalBuffer, 55, 20, 14, 12, lightningOnBuffer)
        for i = 1, 3 do 
            if (i == lightningAnimationTick) then 
                gpu.setBackground(0xDDC01D)
            else
                gpu.setBackground(0xB3970E)
            end
            gpu.set(53 + 4*i, 34, "  ")
        end
    else
        gpu.bitblt(globalBuffer, 55, 20, 14, 12, lightningOffBuffer)
        if (lightningAnimationTick == 1) then
            gpu.setBackground(0x8B8B8B)
        else
            gpu.setBackground(0x666666)
        end
        for i = 1, 3 do 
            gpu.set(53 + 4*i, 34, "  ")
        end
    end

    gpu.setActiveBuffer(0)
end

local function Update()
    UpdateStats()

    if wiredBatteryEU < wiredLowerBound then
        wiredCharging = true
    end
    if wiredBatteryEU >= wiredUpperBound then
        wiredCharging = false
    end
    if wirelessBatteryEU + wirelessNetworkEU < wirelessLowerBound then
        wirelessCharging = true
    end
    if wirelessBatteryEU + wirelessNetworkEU >= wirelessUpperBound then
        wirelessCharging = false
    end

    RSWiredCharge.setOutput(sideRSWiredCharge, wiredCharging and 15 or 0)
    batteryWireless.setWorkAllowed(wirelessCharging)

    UpdateGlobalBuffer()

    wiredSlider:Update(wiredBatteryEU, 0)
    wirelessSlider:Update(wirelessBatteryEU, wirelessBatteryEU + wirelessNetworkEU)

    wiredLowerBound = math.tointeger(wiredSlider.points[wiredSlider.sliderLower])
    wiredUpperBound = math.tointeger(wiredSlider.points[wiredSlider.sliderUpper])
    wirelessLowerBound = math.tointeger(wirelessSlider.points[wirelessSlider.sliderLower])
    wirelessUpperBound = math.tointeger(wirelessSlider.points[wirelessSlider.sliderUpper])
end

local function main()
    initBuffer()
    wiredSlider = EUSlider:new(27, 5)
    wirelessSlider = EUSlider:new(71, 5)
    while true do
        eventName, _, eventX, eventY = event.pull(0)
        Update()
        gpu.bitblt(0, 1 + globalBufferOffsetX, 1, 100, 50, globalBuffer)
        -- os.sleep(0.05)
    end
end

main()