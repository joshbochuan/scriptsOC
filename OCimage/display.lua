local shell = require("shell")
local component = require("component")
local gpu = component.gpu
local args = {...}

-- Resolve the file path relative to the current shell directory
local filepath = shell.resolve(args[1] or "data.txt")

local function readFile(filePath)
    -- Open the file safely
    local file, err = io.open(filepath, "r")
    if not file then
        io.stderr:write("Failed to open file: " .. tostring(err) .. "\n")
        return
    end

    -- Read line by line to build the rows
    local res = {}
    for line in file:lines() do
        local row = {}
        -- Match every sequence of characters that is NOT '#'
        for cell in line:gmatch("[^#]+") do
            table.insert(row, cell)
        end
        table.insert(res, row)
    end

    file:close()
    return res
end

local function displayImage(grid)
    local imageBuf = gpu.allocateBuffer()
    gpu.setActiveBuffer(imageBuf)
    for i = 1, #grid do
        for j = 1, #grid[i] do
            gpu.setBackground(tonumber(grid[i][j], 16))
            gpu.set(j, i, " ")
        end
    end
    gpu.bitblt()
    gpu.setActiveBuffer(0)
    gpu.freeBuffer(imageBuf)
end

local function main()
    local grid = readFile(filepath)
    displayImage(grid)
end

main()