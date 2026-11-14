-- GearVitals: data fetchers. Every fetcher takes an inventory slot ID and
-- returns text, r, g, b, iconTexture (icon optional) or nil when nothing applies.
-- Nothing in this file touches frames, so it can be reused by any UI.

local addonName, GV = ...

local ICON_TEXTURES = {
    socket         = "Interface\\Icons\\INV_Jewelcrafting_70_CutGem01_Rainbow",
    enchant_yes    = "Interface\\RaidFrame\\ReadyCheck-Ready",
    enchant_no     = "Interface\\RaidFrame\\ReadyCheck-NotReady",
    quality_circle = "Interface\\Common\\WhiteCircle",
}
GV.ICON_TEXTURES = ICON_TEXTURES

-- Slots that can normally carry an enchant
local ENCHANTABLE_SLOTS = {
    [2] = true, [5] = true, [8] = true, [9] = true, [10] = true,
    [11] = true, [12] = true, [15] = true, [16] = true,
}

local GetDetailedItemLevelInfo = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo

local function GetItemLinkForSlot(slotID)
    return GetInventoryItemLink("player", slotID)
end

local function GetTooltipLines(slotID)
    local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", slotID)
    if not ok or not data or not data.lines then return nil end
    return data.lines
end

function GV.GetItemEnchantID(itemLink)
    if not itemLink then return nil end
    return tonumber(itemLink:match("item:%d+:(%d+)"))
end

function GV.GetDurabilityColor(pct)
    if pct >= 80 then
        return 0, 1, 0
    elseif pct >= 50 then
        return 1, 1, 0
    elseif pct >= 25 then
        return 1, 0.5, 0
    end
    return 1, 0, 0
end

local DataFetchers = {}
GV.DataFetchers = DataFetchers

DataFetchers.ilvl = function(slotID)
    local itemLink = GetItemLinkForSlot(slotID)
    if not itemLink then return nil end
    local effectiveLevel, _, baseLevel = GetDetailedItemLevelInfo(itemLink)
    local level = effectiveLevel or baseLevel
    if level then
        return tostring(level), 1, 1, 0, nil
    end
    return nil
end

DataFetchers.durability = function(slotID)
    local current, maximum = GetInventoryItemDurability(slotID)
    if not current or not maximum or maximum == 0 then return nil end
    local pct = (current / maximum) * 100
    local r, g, b = GV.GetDurabilityColor(pct)
    return string.format("%.0f%%", pct), r, g, b, nil
end

DataFetchers.sockets = function(slotID)
    local itemLink = GetItemLinkForSlot(slotID)
    if not itemLink then return nil end

    -- item:itemID:enchant:gem1:gem2:gem3:gem4:...
    local itemString = itemLink:match("item:([%-?%d:]+)")
    if not itemString then return nil end

    local parts = { strsplit(":", itemString) }
    local socketCount, firstGemID = 0, nil
    for i = 3, 6 do
        local gemID = tonumber(parts[i])
        if gemID and gemID > 0 then
            socketCount = socketCount + 1
            firstGemID = firstGemID or gemID
        end
    end
    if socketCount == 0 then return nil end

    local gemIcon = ICON_TEXTURES.socket
    if firstGemID then
        local _, _, _, _, _, _, _, _, _, gemTexture = C_Item.GetItemInfo("item:" .. firstGemID)
        if gemTexture then gemIcon = gemTexture end
    end
    return tostring(socketCount), 0.5, 0.5, 1.0, gemIcon
end

DataFetchers.enchant = function(slotID)
    local itemLink = GetItemLinkForSlot(slotID)
    if not itemLink then return nil end
    local enchantID = GV.GetItemEnchantID(itemLink)
    if enchantID and enchantID > 0 then
        return "", 0, 1, 0, ICON_TEXTURES.enchant_yes
    elseif ENCHANTABLE_SLOTS[slotID] then
        return "", 1, 0, 0, ICON_TEXTURES.enchant_no
    end
    return nil
end

DataFetchers.upgrade = function(slotID)
    if not GetItemLinkForSlot(slotID) then return nil end
    local lines = GetTooltipLines(slotID)
    if not lines then return nil end

    for _, line in ipairs(lines) do
        local text = line.leftText
        if text then
            local current, max = text:match("Upgrade Level: (%d+)/(%d+)")
            if not current then
                current, max = text:match("(%d+)/(%d+)")
                if current and tonumber(max) < 4 then current = nil end
            end
            if current then
                return string.format("%s/%s", current, max), 1, 0.6, 0, nil
            end
        end
    end
    return nil
end

local QUALITY_DATA = {
    [0] = { letter = "P", color = { 0.61, 0.61, 0.61 } },
    [1] = { letter = "C", color = { 1.00, 1.00, 1.00 } },
    [2] = { letter = "U", color = { 0.12, 1.00, 0.00 } },
    [3] = { letter = "R", color = { 0.00, 0.44, 0.87 } },
    [4] = { letter = "E", color = { 0.64, 0.21, 0.93 } },
    [5] = { letter = "L", color = { 1.00, 0.50, 0.00 } },
    [6] = { letter = "A", color = { 0.90, 0.80, 0.50 } },
    [7] = { letter = "H", color = { 0.00, 0.80, 1.00 } },
}

DataFetchers.quality = function(slotID)
    local quality = GetInventoryItemQuality("player", slotID)
    local data = quality and QUALITY_DATA[quality]
    if not data then return nil end
    return data.letter, data.color[1], data.color[2], data.color[3], nil
end

DataFetchers.tertiary = function(slotID)
    if not GetItemLinkForSlot(slotID) then return nil end
    local lines = GetTooltipLines(slotID)
    if not lines then return nil end

    local found = {}
    for _, line in ipairs(lines) do
        local text = line.leftText
        if text then
            if text:match("Speed") then table.insert(found, "S") end
            if text:match("Leech") then table.insert(found, "L") end
            if text:match("Avoidance") then table.insert(found, "A") end
            if text:match("Indestructible") then table.insert(found, "I") end
        end
    end
    if #found > 0 then
        return table.concat(found, ","), 0, 1, 1, nil
    end
    return nil
end

DataFetchers.mainStat = function(slotID)
    if not GetItemLinkForSlot(slotID) then return nil end
    local lines = GetTooltipLines(slotID)
    if not lines then return nil end

    for _, line in ipairs(lines) do
        local text = line.leftText
        if text then
            local value = text:match("%+?(%d+)%s+Strength")
                or text:match("%+?(%d+)%s+Agility")
                or text:match("%+?(%d+)%s+Intellect")
            if value then
                return value, 1, 0.8, 0.6, nil
            end
        end
    end
    return nil
end

DataFetchers.bindType = function(slotID)
    local itemLink = GetItemLinkForSlot(slotID)
    if not itemLink then return nil end
    local _, _, _, _, _, _, _, _, _, _, _, _, _, bindType = C_Item.GetItemInfo(itemLink)
    if bindType == 2 then
        return "BoE", 1, 0.8, 0, nil
    elseif bindType == 1 then
        return "BoP", 0.6, 0.6, 0.6, nil
    end
    return nil
end

DataFetchers.crafted = function(slotID)
    if not GetItemLinkForSlot(slotID) then return nil end
    local lines = GetTooltipLines(slotID)
    if not lines then return nil end

    for _, line in ipairs(lines) do
        local text = line.leftText
        if text and text:match("Quality") then
            local quality = tonumber(text:match("(%d)"))
            if quality and quality >= 1 and quality <= 5 then
                return "Q" .. quality, 1, 0.8, 0, nil
            end
        end
    end
    return nil
end

function GV.GetDataForType(dataType, slotID)
    local fetcher = dataType ~= "none" and DataFetchers[dataType]
    if not fetcher then return nil end
    return fetcher(slotID)
end

-- Allow other addons to add data types. label shows in the settings panel,
-- color is used for the settings preview, fetcher follows the contract above.
function GV.RegisterDataType(key, label, color, fetcher)
    if type(key) ~= "string" or type(fetcher) ~= "function" then return false end
    if not DataFetchers[key] then
        table.insert(GV.DATA_TYPES, key)
    end
    DataFetchers[key] = fetcher
    GV.DATA_TYPE_LABELS[key] = label or key
    GV.DATA_TYPE_COLORS[key] = color or { 0.8, 0.8, 0.8 }
    if not GV.DEFAULTS.dataTypeConfig[key] then
        GV.DEFAULTS.dataTypeConfig[key] = { fontSize = nil, iconPosition = "left" }
    end
    if GearVitals_Settings and GearVitals_Settings.dataTypeConfig and not GearVitals_Settings.dataTypeConfig[key] then
        GearVitals_Settings.dataTypeConfig[key] = { fontSize = nil, iconPosition = "left" }
    end
    return true
end
