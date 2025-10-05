-- Automatic Ars Nouveau Imbuement Chamber and Enchanting Apparatus Craft
-- If crafting with AE2 or Refined Storage, blocking mode should be enabled 

-- Configure these tags to match your setup
local input_chest_tag = "ender_chest_3"
local output_chest_tag = "ender_chest_2"
local core_crafter_tag = "tile_13"


-- Start of script
local input_chest = nil
local output_chest = nil
local core_crafter = nil
local pedestals = {} -- All peripheral that arent the above

local function printTable(tbl)
    for key, value in pairs(tbl) do
        print(key, type(value))
    end
end

function matchPeripheral(tag, id)
    if string.find(id, tag) then
        return true
    end
    
    local type = peripheral.getType(id)
    if type and string.find(type, tag) then
        return true
    end

    return false
end

function getItemsList(peripheral)
    -- Returns a list of items in the peripheral
    local items_ = peripheral.list()
    local items = {}
    for slot, item in pairs(items_) do
        local item = {
            slot = slot,
            item = item
        }
        table.insert(items, item)
    end
    return items
end

function allToOutputChest()
    print("Moving all items to output chest...")
    core_crafter.pushItems(output_chest.name, 1, 64)
    for _, pedestal in ipairs(pedestals) do
        local pedestal_items = pedestal.list()
        for slot, item in pairs(pedestal_items) do
            pedestal.pushItems(output_chest.name, slot, 64)
        end
    end
end

for _, id in ipairs(peripheral.getNames()) do
    status = matchPeripheral(input_chest_tag, id)
    if status then
        input_chest = peripheral.wrap(id)
        input_chest.name = id
        goto continue
    end

    status = matchPeripheral(output_chest_tag, id)
    if status then
        output_chest = peripheral.wrap(id)
        output_chest.name = id
        goto continue
    end

    status = matchPeripheral(core_crafter_tag, id)
    if status then
        core_crafter = peripheral.wrap(id)
        core_crafter.name = id
        goto continue
    end

    status = matchPeripheral("modem", id)
    if status then
        -- Ignore the modem hub
        goto continue
    end

    local per = peripheral.wrap(id)
    per.name = id
    table.insert(pedestals, per)

    ::continue::
end

if not input_chest then
    print("No input chest found")
    return
end

if not output_chest then
    print("No output chest found")
    return
end

if not core_crafter then
    print("No Core Crafter found")
    return
end

if #pedestals == 0 then
    print("No pedestals found")
    return
end

print("Input Chest: ", input_chest.name)
print("Output Chest: ", output_chest.name)
print("Core Crafter: ", core_crafter.name)
print("Pedestals: (" .. #pedestals .. ")")
for _, pedestal in ipairs(pedestals) do
    print(" - ", pedestal.name, peripheral.getType(pedestal.name))
end

allToOutputChest()
print("Setup complete.")
print("Waiting for craft requests...")
while true do
    items = input_chest.list()
    items_count = #items

    if items_count < 2 then
        goto continue        
    end

    if items_count > (#pedestals + 1) then
        print("Too many items in input chest.")
        return
    end

    print("Processing " .. items_count .. " items...")
    for _, item in ipairs(items) do
        print(" - ", item.name, item.count)
    end

    local pedestal_index = 1
    while true do
        local items = getItemsList(input_chest)
        if #items < 2 then
            break
        end

        if pedestal_index > #pedestals then
            print("Cannot push more items, no more pedestals available")
            return
        end

        local item = items[#items]
        print("Pushing " .. item.item.name .. " to pedestal " .. pedestals[pedestal_index].name)
        input_chest.pushItems(pedestals[pedestal_index].name, item.slot, 1)
        pedestal_index = pedestal_index + 1
    end

    -- Push the main item to the Core Crafter
    local items = getItemsList(input_chest)
    local main_item = items[1].item
    print("Pushing main item " .. main_item.name .. " to Core Crafter")
    input_chest.pushItems(core_crafter.name, items[1].slot, 1)

    print("Waiting for craft to complete...")
    while true do
        local chamber_items = core_crafter.list()
        if #chamber_items ~= 0 then
            local slot, item = next(chamber_items)

            if item.name ~= main_item.name then
                print("Craft complete: " .. item.name .. " x" .. item.count)
                allToOutputChest()
                break
            end
        end
    end

    ::continue::
end
