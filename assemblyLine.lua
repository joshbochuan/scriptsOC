local component = require("component")
local sides = require("sides")

local rs = component.redstone
local trans = {
    component.proxy("af7245b8-5ecf-4e30-9f23-ee4127d882cd"),
    component.proxy("6223b421-26d9-4c48-b605-48fcd7b8f39b"),
    component.proxy("cd4e0af4-82dd-43c9-9f9b-aa7f66e0e8e1"),
    component.proxy("f41a6881-df8d-446c-98d8-917adeaf7caa"),
    component.proxy("ab6e59c2-0f12-495d-b696-ddd0f5a7b02c"),
    component.proxy("6f11591a-12f4-4c79-a6a0-890a71c554f6"),
    component.proxy("06a2c84a-e42b-402a-aaa3-906fbbb717c7"),
    component.proxy("f8df8a90-b853-4f0e-9aba-4dfae20b7f99"),
    component.proxy("4027e553-6924-4e77-8909-8827a0b95e40"),
    component.proxy("f306c8fb-9e81-487d-96c0-9b708fd5eb75"),
    component.proxy("9de6b459-067b-437d-a472-1b19598d22a3"),
    component.proxy("b89847ca-cc2f-4e5d-b78e-a694375cc7eb"),
    component.proxy("ca4f38cb-29e5-4f23-adcf-f733de841b78"),
    component.proxy("5d8d7c0a-8ac9-4468-82fd-534a8f209401"),
    component.proxy("e86322ea-8c06-4751-a9df-0c3eac241cee"),
    component.proxy("0d5ed6d6-ce48-4c91-a983-0807abf29e27"),
    component.proxy("ea3279f2-0643-44a7-9a38-38e589bb0199"),
    component.proxy("05716d89-3790-499a-bd56-9b5494e1937e"),
    component.proxy("03acf3ed-0d36-429d-8de4-5963f00ddd0e"),
    component.proxy("24c49f51-2ec3-4db8-a29b-2644b0e78f6e")
} -- 16 item inventory, 4 fluid tanks

local sideTransItemInput = sides.north
local sideTransDriveInput = sides.east
local sideTransOutput = sides.west
local sideRedstoneInput = sides.north

local prevRecipe = {{}, {}}

local function deep_equal(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end

    for k, v in pairs(a) do
        if not deep_equal(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

local function getNextRecipe()
    local res = {{}, {}} -- returns {item, fluid}
    if trans[1].getSlotStackSize(sideTransItemInput, 2) == 0 then return res end

    local itemTable = {}
    -- item stored as {id, damage, label}
    for i = 1, 16 do
        if (trans[i].getSlotStackSize(sideTransItemInput, 2) == 0) then break end
        itemTable = trans[i].getStackInSlot(sideTransItemInput, 2)
        res[1][i] = {itemTable["id"], itemTable["damage"], itemTable["label"]}
    end

    for i = 17, 20 do
        if (trans[i].getTankLevel(sideTransItemInput, 1) == 0) then break end
        itemTable = trans[i].getFluidInTank(sideTransItemInput, 1)
        if (itemTable["id"] == nil) then break end
        res[2][i-16] = {itemTable["id"], itemTable["label"]}
    end

    return res
end

local function LastTransferComplete()
    for i = 1, 20 do
        if trans[i].getSlotStackSize(sideTransOutput, 7) == 0 then return false end
    end
    return true
end

local function TransferRecipe()
    for i = 1, 20 do trans[i].transferItem(sideTransOutput, sideTransDriveInput, 1, 7, 1) end

    while true do
        local done = true
        for i = 1, 20 do
            if trans[i].getSlotStackSize(sideTransDriveInput, 7) == 0 then done = false end
        end
        if done then break end
        os.sleep(0.25)
        print(os.time() * 20 .. " - \27[33mrecipe transfer delayed, retry in 0.25s\27[37m")
    end

    for i = 1, 20 do trans[i].transferItem(sideTransDriveInput, sideTransOutput, 1, 7, 1) end
end

local function Update()
    local nextRecipe = getNextRecipe()
    if deep_equal(nextRecipe, {{}, {}}) then return end

    local unlock = 
        (rs.getInput(sideRedstoneInput) == 0)
        or (deep_equal(prevRecipe, nextRecipe))
        
    if not unlock then return end
    if not LastTransferComplete() then return end

    TransferRecipe()
    print(os.time() * 20 .. " - \27[32msuccessfully transferred recipe\27[37m")
    for i = 1, #nextRecipe[1] do
        print(string.format("%-14s", nextRecipe[1][i][1] .. "/" .. nextRecipe[1][i][2]) .. "\27[33m" .. nextRecipe[1][i][3] .. "\27[37m")
    end
    for i = 1, #nextRecipe[2] do
        print(string.format("%-14s", nextRecipe[2][i][1]) .. "\27[36m" .. nextRecipe[2][i][2] .. "\27[37m")
    end
    prevRecipe = nextRecipe
end

local function main()
    print(os.time() * 20 .. " - program start")
    while true do
        Update()
        os.sleep(1)
    end
end

main()