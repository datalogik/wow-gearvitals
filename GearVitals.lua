-- GearVitals: Display item level and durability on character slots

local GearVitals = {
    frame = CreateFrame("Frame"),
    initialized = false
}

-- Character slot frame names (slot 4 is shirt, which we skip)
local SlotFrames = {
    "CharacterHeadSlot",
    "CharacterNeckSlot",
    "CharacterShoulderSlot",
    "",  -- Shirt slot (skipped)
    "CharacterChestSlot",
    "CharacterWaistSlot",
    "CharacterLegsSlot",
    "CharacterFeetSlot",
    "CharacterWristSlot",
    "CharacterHandsSlot",
    "CharacterFinger0Slot",
    "CharacterFinger1Slot",
    "CharacterTrinket0Slot",
    "CharacterTrinket1Slot",
    "CharacterBackSlot",
    "CharacterMainHandSlot",
    "CharacterSecondaryHandSlot",
}

-- Initialize font strings for item level and durability
local function InitializeFontStrings()
    for slotID = 1, 17 do
        local slotFrame = SlotFrames[slotID]

        if slotFrame ~= "" then
            local slot = _G[slotFrame]

            if slot then
                -- Create item level font string (bottom)
                if not _G[slotFrame.."_ItemLevel"] then
                    local ilvlText = slot:CreateFontString(slotFrame.."_ItemLevel", "OVERLAY")
                    ilvlText:SetFontObject(GameFontNormalSmall)
                    ilvlText:SetTextColor(1, 1, 0) -- Yellow
                    ilvlText:SetPoint("BOTTOM", slot, "BOTTOM", 0, 2)
                    ilvlText:SetShadowColor(0, 0, 0, 1)
                    ilvlText:SetShadowOffset(1, -1)
                end

                -- Create durability font string (top)
                if not _G[slotFrame.."_Durability"] then
                    local durText = slot:CreateFontString(slotFrame.."_Durability", "OVERLAY")
                    durText:SetFontObject(GameFontNormalSmall)
                    durText:SetPoint("TOP", slot, "TOP", 0, -2)
                    durText:SetShadowColor(0, 0, 0, 1)
                    durText:SetShadowOffset(1, -1)
                end
            end
        end
    end
end

-- Get item level for a slot
local function GetItemLevelForSlot(slotID)
    local itemLink = GetInventoryItemLink("player", slotID)

    if not itemLink then
        return nil
    end

    -- Get item level using GetDetailedItemLevelInfo
    local effectiveLevel, _, baseLevel = GetDetailedItemLevelInfo(itemLink)

    return effectiveLevel or baseLevel
end

-- Get durability percentage for a slot
local function GetDurabilityForSlot(slotID)
    local current, maximum = GetInventoryItemDurability(slotID)

    if not current or not maximum or maximum == 0 then
        return nil
    end

    local percentage = (current / maximum) * 100
    return percentage
end

-- Get color based on durability percentage
local function GetDurabilityColor(percentage)
    if percentage >= 80 then
        return 0, 1, 0  -- Green
    elseif percentage >= 50 then
        return 1, 1, 0  -- Yellow
    elseif percentage >= 25 then
        return 1, 0.5, 0  -- Orange
    else
        return 1, 0, 0  -- Red
    end
end

-- Update all slot displays
local function UpdateAllSlots()
    if not CharacterFrame:IsShown() then
        return
    end

    for slotID = 1, 17 do
        local slotFrame = SlotFrames[slotID]

        if slotFrame ~= "" then
            local ilvlText = _G[slotFrame.."_ItemLevel"]
            local durText = _G[slotFrame.."_Durability"]

            if ilvlText and durText then
                -- Update item level
                local itemLevel = GetItemLevelForSlot(slotID)
                if itemLevel then
                    ilvlText:SetText(itemLevel)
                    ilvlText:Show()
                else
                    ilvlText:SetText("")
                    ilvlText:Hide()
                end

                -- Update durability
                local durability = GetDurabilityForSlot(slotID)
                if durability then
                    local r, g, b = GetDurabilityColor(durability)
                    durText:SetTextColor(r, g, b)
                    durText:SetText(string.format("%.0f%%", durability))
                    durText:Show()
                else
                    durText:SetText("")
                    durText:Hide()
                end
            end
        end
    end
end

-- Hide all displays
local function HideAllDisplays()
    for slotID = 1, 17 do
        local slotFrame = SlotFrames[slotID]

        if slotFrame ~= "" then
            local ilvlText = _G[slotFrame.."_ItemLevel"]
            local durText = _G[slotFrame.."_Durability"]

            if ilvlText then
                ilvlText:Hide()
            end

            if durText then
                durText:Hide()
            end
        end
    end
end

-- Event handler
GearVitals.frame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local addonName = ...
        if addonName == "GearVitals" then
            -- Initialize saved variables
            if not GearVitals_Settings then
                GearVitals_Settings = {
                    enabled = true
                }
            end

            GearVitals.frame:UnregisterEvent("ADDON_LOADED")
        end
    end

    if event == "PLAYER_ENTERING_WORLD" and not GearVitals.initialized then
        GearVitals.initialized = true

        -- Initialize font strings
        InitializeFontStrings()

        -- Register additional events
        GearVitals.frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        GearVitals.frame:RegisterEvent("UPDATE_INVENTORY_DURABILITY")

        -- Hook into character frame show/hide
        CharacterFrame:HookScript("OnShow", function()
            UpdateAllSlots()
        end)

        CharacterFrame:HookScript("OnHide", function()
            HideAllDisplays()
        end)

        -- Initial update if character frame is already open
        if CharacterFrame:IsShown() then
            UpdateAllSlots()
        end
    end

    if event == "PLAYER_EQUIPMENT_CHANGED" then
        -- Small delay to ensure item data is loaded
        C_Timer.After(0.1, UpdateAllSlots)
    end

    if event == "UPDATE_INVENTORY_DURABILITY" then
        UpdateAllSlots()
    end
end)

-- Register initial events
GearVitals.frame:RegisterEvent("ADDON_LOADED")
GearVitals.frame:RegisterEvent("PLAYER_ENTERING_WORLD")

-- Slash command to toggle the addon
SLASH_GEARVITALS1 = "/gearvitals"
SLASH_GEARVITALS2 = "/gv"

SlashCmdList["GEARVITALS"] = function(msg)
    if GearVitals_Settings.enabled then
        GearVitals_Settings.enabled = false
        HideAllDisplays()
        print("|cff00ff00GearVitals:|r Disabled")
    else
        GearVitals_Settings.enabled = true
        UpdateAllSlots()
        print("|cff00ff00GearVitals:|r Enabled")
    end
end
