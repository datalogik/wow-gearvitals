-- GearVitals: integration with the default Blizzard character frame.
-- This is just one consumer of the attach API in Overlay.lua.

local addonName, GV = ...

local toggleButton = nil
local attached = false

local function UpdateToggleText()
    if not toggleButton then return end
    local on = GearVitals_Settings.externalInfo and GearVitals_Settings.externalInfo.enabled
    toggleButton:SetText(on and "Extra Info: On" or "Extra Info: Off")
end
GV.RefreshBlizzardToggle = UpdateToggleText

local function CreateToggleButton()
    if toggleButton then return end
    local btn = CreateFrame("Button", "GearVitalsExternalInfoToggle", CharacterFrame, "UIPanelButtonTemplate")
    btn:SetSize(120, 22)
    btn:SetPoint("TOP", CharacterWristSlot, "BOTTOM", 45, -4)
    btn:GetFontString():SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    btn:SetScript("OnClick", function()
        if not GearVitals_Settings.externalInfo then
            GearVitals_Settings.externalInfo = GV.DeepCopy(GV.DEFAULTS.externalInfo)
        end
        GearVitals_Settings.externalInfo.enabled = not GearVitals_Settings.externalInfo.enabled
        UpdateToggleText()
        GV.UpdateAllSlots()
        if GV.RefreshExternalInfoToggle then
            GV.RefreshExternalInfoToggle()
        end
    end)
    toggleButton = btn
    UpdateToggleText()
end

function GV.AttachBlizzardCharacterFrame()
    if attached then return end
    attached = true

    for slotID, frameName in pairs(GV.SLOT_FRAMES) do
        local button = _G[frameName]
        if button then
            GV.AttachSlot(button, slotID, {
                slotKey = frameName,
                cellSize = 10, -- Blizzard slots are ~37px but the layouts were tuned for 10px cells
                infoPosition = GV.EXTERNAL_INFO_POSITIONS[frameName],
                infoOffset = -18, -- overlap the slot art the way the original did
            })
        end
    end

    CreateToggleButton()

    CharacterFrame:HookScript("OnShow", function()
        UpdateToggleText()
        GV.UpdateAllSlots()
    end)
    CharacterFrame:HookScript("OnHide", function()
        GV.UpdateAllSlots() -- buttons are no longer visible so overlays hide themselves
    end)

    if CharacterFrame:IsShown() then
        GV.UpdateAllSlots()
    end
end
