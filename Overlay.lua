local addonName, GV = ...

local overlays = {} -- overlays[slotFrameName] = { [spanIndex] = { frame, text, icon } }
local externalInfoFrames = {} -- externalInfoFrames[slotFrameName] = { frame, text, icon }

-- Icon texture paths for data types
local ICON_TEXTURES = {
    -- Use a generic gem icon (prismatic gem texture)
    socket = "Interface\\Icons\\INV_Jewelcrafting_70_CutGem01_Rainbow",
    enchant_yes = "Interface\\RaidFrame\\ReadyCheck-Ready",
    enchant_no = "Interface\\RaidFrame\\ReadyCheck-NotReady",
    quality_circle = "Interface\\Common\\WhiteCircle",  -- Solid circle texture
}

function GV.InitOverlays()
    -- Overlays are created dynamically per span, no pre-initialization needed
    overlays = {}
end

-- Returns the span config for a given slot frame
function GV.GetSpanConfig(frameName)
    local settings = GearVitals_Settings
    if settings.mode == "perslot" and settings.slots[frameName] then
        return settings.slots[frameName].spans
    end
    return settings.global.spans
end

-- Get item link for a slot
local function GetItemLinkForSlot(slotID)
    return GetInventoryItemLink("player", slotID)
end

-- Data type fetchers - each returns: text, r, g, b, icon (icon is optional)
local DataFetchers = {}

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

    -- Parse item link for gem info
    -- Format: item:itemID:enchant:gem1:gem2:gem3:gem4:...
    local itemString = string.match(itemLink, "item:([%-?%d:]+)")
    if not itemString then return nil end

    local parts = {strsplit(":", itemString)}
    -- parts[1] = itemID, parts[2] = enchant, parts[3+] = gems
    local socketCount = 0
    local firstGemID = nil

    -- Check gem slots (typically positions 3-6 in the item string)
    for i = 3, 6 do
        if parts[i] and tonumber(parts[i]) and tonumber(parts[i]) > 0 then
            socketCount = socketCount + 1
            if not firstGemID then
                firstGemID = tonumber(parts[i])
            end
        end
    end

    if socketCount == 0 then return nil end

    -- Try to get gem icon from the first socketed gem
    local gemIcon = ICON_TEXTURES.socket
    if firstGemID then
        local gemItemLink = "item:" .. firstGemID
        local _, _, _, _, _, _, _, _, _, gemTexture = C_Item.GetItemInfo(gemItemLink)
        if gemTexture then
            gemIcon = gemTexture
        end
    end

    return tostring(socketCount), 0.5, 0.5, 1.0, gemIcon
end

DataFetchers.enchant = function(slotID)
    local itemLink = GetItemLinkForSlot(slotID)
    if not itemLink then return nil end
    local enchantID = GetItemEnchantID(itemLink)
    if enchantID and enchantID > 0 then
        return "", 0, 1, 0, ICON_TEXTURES.enchant_yes  -- Green checkmark icon
    else
        -- Only show X for enchantable slots
        local slotName = GV.SLOT_FRAMES[slotID]
        -- Enchantable: rings, neck, back, main hand, chest, wrist, legs, feet, hands
        if slotName and (
            slotName:match("Ring") or slotName:match("Neck") or slotName:match("Back") or
            slotName:match("MainHand") or slotName:match("Chest") or slotName:match("Wrist") or
            slotName:match("Legs") or slotName:match("Feet") or slotName:match("Hands")
        ) then
            return "", 1, 0, 0, ICON_TEXTURES.enchant_no  -- Red X icon
        end
    end
    return nil
end

DataFetchers.upgrade = function(slotID)
    local itemLink = GetItemLinkForSlot(slotID)
    if not itemLink then return nil end

    -- Check if item is upgradeable by looking for upgrade track info in tooltip
    local success, tooltipData = pcall(C_TooltipInfo.GetInventoryItem, "player", slotID)
    if not success or not tooltipData or not tooltipData.lines then return nil end

    for _, line in ipairs(tooltipData.lines) do
        if line.leftText then
            -- Look for upgrade text patterns like "Upgrade Level: 5/8"
            local current, max = line.leftText:match("Upgrade Level: (%d+)/(%d+)")
            if current and max then
                return string.format("%s/%s", current, max), 1, 0.6, 0, nil
            end
            -- Also check for "Explorer 5/8" type formats or similar upgrade tracks
            current, max = line.leftText:match("(%d+)/(%d+)")
            if current and max and tonumber(max) >= 4 then -- Likely an upgrade track
                return string.format("%s/%s", current, max), 1, 0.6, 0, nil
            end
        end
    end

    return nil
end

DataFetchers.quality = function(slotID)
    -- Use WoW's built-in API to get item quality directly
    local quality = GetInventoryItemQuality("player", slotID)
    if not quality then
        return nil
    end

    -- Map quality numbers to RGB colors and letters
    -- Quality values: 0=Poor, 1=Common, 2=Uncommon, 3=Rare, 4=Epic, 5=Legendary, 6=Artifact, 7=Heirloom
    local qualityData = {
        [0] = { letter = "P", color = {0.61, 0.61, 0.61} }, -- Poor (gray)
        [1] = { letter = "C", color = {1.00, 1.00, 1.00} }, -- Common (white)
        [2] = { letter = "U", color = {0.12, 1.00, 0.00} }, -- Uncommon (green)
        [3] = { letter = "R", color = {0.00, 0.44, 0.87} }, -- Rare (blue)
        [4] = { letter = "E", color = {0.64, 0.21, 0.93} }, -- Epic (purple)
        [5] = { letter = "L", color = {1.00, 0.50, 0.00} }, -- Legendary (orange)
        [6] = { letter = "A", color = {0.90, 0.80, 0.50} }, -- Artifact (gold)
        [7] = { letter = "H", color = {0.00, 0.80, 1.00} }, -- Heirloom (cyan)
    }

    local data = qualityData[quality]
    if data then
        -- Return the quality letter with its color (no icon)
        return data.letter, data.color[1], data.color[2], data.color[3], nil
    end

    -- Fallback for unknown quality
    return nil
end

DataFetchers.tertiary = function(slotID)
    local itemLink = GetItemLinkForSlot(slotID)
    if not itemLink then return nil end

    -- Check tooltip for tertiary stats
    local success, tooltipData = pcall(C_TooltipInfo.GetInventoryItem, "player", slotID)
    if not success or not tooltipData or not tooltipData.lines then return nil end

    local tertiaries = {}
    for _, line in ipairs(tooltipData.lines) do
        if line.leftText then
            local text = line.leftText
            if text:match("Speed") then table.insert(tertiaries, "S") end
            if text:match("Leech") then table.insert(tertiaries, "L") end
            if text:match("Avoidance") then table.insert(tertiaries, "A") end
            if text:match("Indestructible") then table.insert(tertiaries, "I") end
        end
    end

    if #tertiaries > 0 then
        return table.concat(tertiaries, ","), 0, 1, 1, nil
    end
    return nil
end

DataFetchers.mainStat = function(slotID)
    local itemLink = GetItemLinkForSlot(slotID)
    if not itemLink then return nil end

    -- Parse tooltip for main stat (Strength, Agility, or Intellect)
    local success, tooltipData = pcall(C_TooltipInfo.GetInventoryItem, "player", slotID)
    if not success or not tooltipData or not tooltipData.lines then return nil end

    for _, line in ipairs(tooltipData.lines) do
        if line.leftText then
            -- Look for patterns like "+123 Strength" or "+456 Agility"
            local statValue = line.leftText:match("%+?(%d+)%s+Strength")
            if not statValue then
                statValue = line.leftText:match("%+?(%d+)%s+Agility")
            end
            if not statValue then
                statValue = line.leftText:match("%+?(%d+)%s+Intellect")
            end
            if statValue then
                return statValue, 1, 0.8, 0.6, nil
            end
        end
    end
    return nil
end

DataFetchers.bindType = function(slotID)
    local itemLink = GetItemLinkForSlot(slotID)
    if not itemLink then return nil end
    local _, _, _, _, _, _, _, _, _, _, _, _, _, bindType = C_Item.GetItemInfo(itemLink)
    if bindType == 2 then -- LE_ITEM_BIND_ON_EQUIP
        return "BoE", 1, 0.8, 0, nil
    elseif bindType == 1 then -- LE_ITEM_BIND_ON_ACQUIRE
        return "BoP", 0.6, 0.6, 0.6, nil
    end
    return nil
end

DataFetchers.crafted = function(slotID)
    local itemLink = GetItemLinkForSlot(slotID)
    if not itemLink then return nil end

    -- Check if item is crafted by looking for crafting quality
    local success, info = pcall(C_TooltipInfo.GetInventoryItem, "player", slotID)
    if not success or not info or not info.lines then return nil end

    for _, line in ipairs(info.lines) do
        if line.leftText then
            -- Look for crafting quality patterns
            if line.leftText:match("Quality") then
                -- Try to extract quality level (1-5)
                local quality = line.leftText:match("(%d)")
                if quality and tonumber(quality) >= 1 and tonumber(quality) <= 5 then
                    return "Q" .. quality, 1, 0.8, 0, nil  -- "Q1" through "Q5"
                end
            end
        end
    end
    return nil
end

function GV.GetDataForType(dataType, slotID)
    if dataType == "none" or not DataFetchers[dataType] then
        return nil
    end
    return DataFetchers[dataType](slotID)
end

function GV.GetDurabilityColor(pct)
    if pct >= 80 then
        return 0, 1, 0
    elseif pct >= 50 then
        return 1, 1, 0
    elseif pct >= 25 then
        return 1, 0.5, 0
    else
        return 1, 0, 0
    end
end

-- Helper to get enchant ID from item link
function GetItemEnchantID(itemLink)
    if not itemLink then return nil end
    local enchantID = itemLink:match("item:%d+:(%d+)")
    return tonumber(enchantID)
end

-- Create or get external info frame for a slot
local function GetOrCreateExternalInfoFrame(slotFrameName, slotFrame)
    if externalInfoFrames[slotFrameName] then
        return externalInfoFrames[slotFrameName]
    end

    local frame = CreateFrame("Frame", nil, slotFrame)
    local iconTex = frame:CreateTexture(nil, "OVERLAY")
    local fontString = frame:CreateFontString(nil, "OVERLAY")

    local position = GV.EXTERNAL_INFO_POSITIONS[slotFrameName]
    local xOff, yOff = 0, 0

    if position == "right" then
        frame:SetPoint("LEFT", slotFrame, "RIGHT", -18, 0)
    elseif position == "left" then
        frame:SetPoint("RIGHT", slotFrame, "LEFT", 18, 0)
    elseif position == "above" then
        frame:SetPoint("BOTTOM", slotFrame, "TOP", 0, -18)
    end

    frame:SetSize(60, 20)
    fontString:SetPoint("CENTER", frame, "CENTER", 0, 0)
    fontString:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    iconTex:SetSize(12, 12)
    iconTex:SetPoint("LEFT", frame, "LEFT", 0, 0)

    externalInfoFrames[slotFrameName] = {
        frame = frame,
        text = fontString,
        icon = iconTex,
    }

    return externalInfoFrames[slotFrameName]
end

-- Update external info for a slot
local function UpdateExternalInfo(slotFrameName, slotID, slotFrame)
    local settings = GearVitals_Settings

    if not settings.externalInfo or not settings.externalInfo.enabled then
        -- Hide external info if disabled
        if externalInfoFrames[slotFrameName] then
            externalInfoFrames[slotFrameName].frame:Hide()
        end
        return
    end

    local dataType = settings.externalInfo.dataType or "none"
    if dataType == "none" then
        if externalInfoFrames[slotFrameName] then
            externalInfoFrames[slotFrameName].frame:Hide()
        end
        return
    end

    -- Get or create the frame
    local extInfo = GetOrCreateExternalInfoFrame(slotFrameName, slotFrame)
    extInfo.frame:Show()

    -- Fetch data
    local fetcher = DataFetchers[dataType]
    if not fetcher then
        extInfo.text:SetText("")
        extInfo.icon:Hide()
        return
    end

    local text, r, g, b, iconTexture = fetcher(slotID)
    if not text then
        extInfo.text:SetText("")
        extInfo.icon:Hide()
        return
    end

    -- Update text
    extInfo.text:SetText(text)
    extInfo.text:SetTextColor(r or 1, g or 1, b or 1)

    -- Update icon
    if iconTexture then
        extInfo.icon:Show()
        extInfo.icon:SetTexture(iconTexture)
        if dataType == "quality" then
            extInfo.icon:SetVertexColor(r, g, b, 1)
        else
            extInfo.icon:SetVertexColor(1, 1, 1, 1)
        end
        extInfo.text:SetPoint("LEFT", extInfo.icon, "RIGHT", 2, 0)
    else
        extInfo.icon:Hide()
        extInfo.text:SetPoint("CENTER", extInfo.frame, "CENTER", 0, 0)
    end
end

function GV.UpdateAllSlots()
    if not GearVitals_Settings.enabled then
        GV.HideAllOverlays()
        return
    end
    if not CharacterFrame:IsShown() then return end

    for slotID, frameName in pairs(GV.SLOT_FRAMES) do
        local slot = _G[frameName]
        if slot then
            GV.UpdateSlot(frameName, slotID)
            UpdateExternalInfo(frameName, slotID, slot)
        end
    end
end

-- Check if a span is vertical (single column, multiple rows)
local function IsVerticalSpan(cells)
    if #cells < 2 then return false end

    local minRow, maxRow, minCol, maxCol = GV.GetSpanBounds(cells)
    local rows = maxRow - minRow + 1
    local cols = maxCol - minCol + 1

    -- Vertical if it's taller than wide and only 1 column
    return cols == 1 and rows >= 2
end

-- Convert text to vertical format (one character per line)
local function MakeVertical(text)
    local chars = {}
    for i = 1, #text do
        table.insert(chars, text:sub(i, i))
    end
    return table.concat(chars, "\n")
end

function GV.UpdateSlot(frameName, slotID)
    local slot = _G[frameName]
    if not slot then return end

    -- Clear existing overlays for this slot
    if overlays[frameName] then
        for _, overlay in pairs(overlays[frameName]) do
            if overlay.frame then
                overlay.frame:Hide()
            end
        end
    else
        overlays[frameName] = {}
    end

    local spans = GV.GetSpanConfig(frameName)
    if not spans then return end

    local settings = GearVitals_Settings
    local spanIndex = 0

    for _, span in ipairs(spans) do
        local dataType = span.dataType
        if dataType and dataType ~= "none" then
            local text, r, g, b, iconTexture = GV.GetDataForType(dataType, slotID)
            if text then
                spanIndex = spanIndex + 1

                -- Get or create overlay for this span
                local overlay = overlays[frameName][spanIndex]
                if not overlay then
                    local frame = CreateFrame("Frame", nil, slot)
                    local iconTex = frame:CreateTexture(nil, "OVERLAY")
                    local fontString = frame:CreateFontString(nil, "OVERLAY")

                    overlay = {
                        frame = frame,
                        icon = iconTex,
                        text = fontString,
                    }
                    overlays[frameName][spanIndex] = overlay
                end

                -- Calculate span geometry
                local xOff, yOff, width, height = GV.GetSpanGeometry(span.cells)

                -- Determine font size
                local dtConfig = settings.dataTypeConfig[dataType] or {}
                local fontSize = dtConfig.fontSize or settings.baseFontSize or 9

                -- Scale font based on span size to prevent overlap
                local cellCount = #span.cells
                local minRow, maxRow, minCol, maxCol = GV.GetSpanBounds(span.cells)
                local cols = maxCol - minCol + 1
                local rows = maxRow - minRow + 1

                if cellCount >= 4 then
                    fontSize = fontSize + 2
                elseif cellCount == 1 then
                    fontSize = math.max(5, fontSize - 4)
                elseif cellCount == 2 then
                    fontSize = math.max(6, fontSize - 2)
                elseif cellCount == 3 then
                    fontSize = math.max(6, fontSize - 1)
                end

                -- Position the container frame
                overlay.frame:ClearAllPoints()
                overlay.frame:SetPoint("CENTER", slot, "TOPLEFT", xOff, yOff)
                overlay.frame:SetSize(width, height)

                -- Check if this is a vertical span
                local isVertical = IsVerticalSpan(span.cells)

                -- Setup icon
                local iconPos = dtConfig.iconPosition or "left"
                local iconSize = math.min(width, height) - 2

                if iconTexture then
                    overlay.icon:SetTexture(iconTexture)
                    -- Set vertex color if we have RGB values (colorizes the texture)
                    if dataType == "quality" then
                        overlay.icon:SetVertexColor(r, g, b, 1)
                    else
                        overlay.icon:SetVertexColor(1, 1, 1, 1)  -- Reset to white for other icons
                    end
                    overlay.icon:SetSize(iconSize, iconSize)

                    if isVertical then
                        if iconPos == "left" or iconPos == "above" then
                            overlay.icon:SetPoint("TOP", overlay.frame, "TOP", 0, 0)
                        else
                            overlay.icon:SetPoint("BOTTOM", overlay.frame, "BOTTOM", 0, 0)
                        end
                    else
                        if iconPos == "left" then
                            overlay.icon:SetPoint("LEFT", overlay.frame, "LEFT", 0, 0)
                        elseif iconPos == "right" then
                            overlay.icon:SetPoint("RIGHT", overlay.frame, "RIGHT", 0, 0)
                        elseif iconPos == "above" then
                            overlay.icon:SetPoint("TOP", overlay.frame, "TOP", 0, 0)
                        else
                            overlay.icon:SetPoint("BOTTOM", overlay.frame, "BOTTOM", 0, 0)
                        end
                    end
                    overlay.icon:Show()
                else
                    overlay.icon:Hide()
                end

                -- Setup text
                overlay.text:SetFont(STANDARD_TEXT_FONT, fontSize, "OUTLINE")
                overlay.text:SetTextColor(r, g, b)
                overlay.text:SetWidth(0)
                overlay.text:SetHeight(0)

                local displayText = text
                if isVertical then
                    displayText = MakeVertical(displayText)
                end

                overlay.text:ClearAllPoints()
                if iconTexture then
                    -- Position text relative to icon
                    if isVertical then
                        if iconPos == "left" or iconPos == "above" then
                            overlay.text:SetPoint("TOP", overlay.icon, "BOTTOM", 0, -1)
                        else
                            overlay.text:SetPoint("BOTTOM", overlay.icon, "TOP", 0, 1)
                        end
                    else
                        if iconPos == "left" then
                            overlay.text:SetPoint("LEFT", overlay.icon, "RIGHT", 2, 0)
                        elseif iconPos == "right" then
                            overlay.text:SetPoint("RIGHT", overlay.icon, "LEFT", -2, 0)
                        elseif iconPos == "above" then
                            overlay.text:SetPoint("TOP", overlay.icon, "BOTTOM", 0, -1)
                        else
                            overlay.text:SetPoint("BOTTOM", overlay.icon, "TOP", 0, 1)
                        end
                    end
                else
                    -- No icon, center text
                    overlay.text:SetPoint("CENTER", overlay.frame, "CENTER", 0, 0)
                end

                overlay.text:SetText(displayText)
                overlay.frame:Show()
            end
        end
    end
end

function GV.HideAllOverlays()
    for _, slotOverlays in pairs(overlays) do
        for _, overlay in pairs(slotOverlays) do
            if overlay.frame then
                overlay.frame:Hide()
            end
        end
    end

    -- Also hide external info frames
    for _, extInfo in pairs(externalInfoFrames) do
        if extInfo.frame then
            extInfo.frame:Hide()
        end
    end
end

function GV.UpdateFontSize()
    -- Font size is now applied per-span during UpdateAllSlots
    GV.UpdateAllSlots()
end
