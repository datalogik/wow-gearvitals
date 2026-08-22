-- GearVitals 3.0 - Customizable gear slot overlays with 4x4 grid layout

local addonName, GV = ...

local frame = CreateFrame("Frame")
local initialized = false
local externalInfoToggleButton = nil

-- Create toggle button for external info display
local function CreateExternalInfoToggle()
    if externalInfoToggleButton then return end

    local btn = CreateFrame("Button", "GearVitalsExternalInfoToggle", CharacterFrame, "UIPanelButtonTemplate")
    btn:SetSize(120, 22)
    btn:SetPoint("TOP", CharacterWristSlot, "BOTTOM", 45, -4)
    btn:SetText("Extra Info: Off")
    btn:GetFontString():SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")

    btn:SetScript("OnClick", function()
        if not GearVitals_Settings.externalInfo then
            GearVitals_Settings.externalInfo = GV.DeepCopy(GV.DEFAULTS.externalInfo)
        end
        GearVitals_Settings.externalInfo.enabled = not GearVitals_Settings.externalInfo.enabled

        if GearVitals_Settings.externalInfo.enabled then
            btn:SetText("Extra Info: On")
        else
            btn:SetText("Extra Info: Off")
        end

        GV.UpdateAllSlots()

        -- Also notify settings panel to refresh if it's open
        if GV.RefreshExternalInfoToggle then
            GV.RefreshExternalInfoToggle()
        end
    end)

    CharacterFrame:HookScript("OnShow", function()
        if GearVitals_Settings.externalInfo and GearVitals_Settings.externalInfo.enabled then
            btn:SetText("Extra Info: On")
        else
            btn:SetText("Extra Info: Off")
        end
    end)

    externalInfoToggleButton = btn
end

-- Migrate from v1 (simple enabled flag) or v2 (5 position system) to v3 (span-based 4x4 grid)
local function MigrateSettings()
    local s = GearVitals_Settings

    -- Detect v1 format (only has enabled field)
    if s and s.enabled ~= nil and not s.mode and not s.fontSize and not s.baseFontSize then
        local wasEnabled = s.enabled
        GearVitals_Settings = GV.DeepCopy(GV.DEFAULTS)
        GearVitals_Settings.enabled = wasEnabled
        return
    end

    -- Detect v2 format (has mode, fontSize, global table with position keys)
    if s and s.mode and s.fontSize and s.global then
        -- Check if global has old position keys (topLeft, top, etc)
        if s.global.topLeft or s.global.top or s.global.topRight or s.global.bottom or s.global.center then
            -- Migrate v2 -> v3
            local wasEnabled = s.enabled
            local oldMode = s.mode
            local oldFontSize = s.fontSize

            -- Map old positions to default span cells
            local positionToCells = {
                topLeft  = {1},
                top      = {2, 3},
                topRight = {4},
                center   = {6, 7, 10, 11},
                bottom   = {14, 15},
            }

            local newSpans = {}
            for pos, dataType in pairs(s.global) do
                if positionToCells[pos] and dataType ~= "none" then
                    table.insert(newSpans, {
                        cells = positionToCells[pos],
                        dataType = dataType
                    })
                end
            end

            -- Create new v3 settings
            GearVitals_Settings = GV.DeepCopy(GV.DEFAULTS)
            GearVitals_Settings.enabled = wasEnabled
            GearVitals_Settings.mode = oldMode
            GearVitals_Settings.baseFontSize = oldFontSize
            GearVitals_Settings.global.spans = newSpans

            -- Migrate per-slot configs if they exist
            if s.slots then
                for slotName, slotConfig in pairs(s.slots) do
                    local slotSpans = {}
                    for pos, dataType in pairs(slotConfig) do
                        if positionToCells[pos] and dataType ~= "none" then
                            table.insert(slotSpans, {
                                cells = positionToCells[pos],
                                dataType = dataType
                            })
                        end
                    end
                    if #slotSpans > 0 then
                        GearVitals_Settings.slots[slotName] = { spans = slotSpans }
                    end
                end
            end
        end
    end
end

frame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local name = ...
        if name == addonName then
            if not GearVitals_Settings then
                GearVitals_Settings = GV.DeepCopy(GV.DEFAULTS)
            end
            MigrateSettings()
            GV.EnsureDefaults(GearVitals_Settings, GV.DEFAULTS)
            self:UnregisterEvent("ADDON_LOADED")
        end

    elseif event == "PLAYER_ENTERING_WORLD" and not initialized then
        initialized = true
        GV.InitOverlays()
        CreateExternalInfoToggle()

        self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        self:RegisterEvent("UPDATE_INVENTORY_DURABILITY")

        CharacterFrame:HookScript("OnShow", function()
            GV.UpdateAllSlots()
        end)
        CharacterFrame:HookScript("OnHide", function()
            GV.HideAllOverlays()
        end)

        if CharacterFrame:IsShown() then
            GV.UpdateAllSlots()
        end

    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        C_Timer.After(0.1, GV.UpdateAllSlots)

    elseif event == "UPDATE_INVENTORY_DURABILITY" then
        GV.UpdateAllSlots()
    end
end)

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")

-- Slash commands
SLASH_GEARVITALS1 = "/gearvitals"
SLASH_GEARVITALS2 = "/gv"

SlashCmdList["GEARVITALS"] = function(msg)
    msg = strtrim(msg):lower()
    if msg == "toggle" then
        GearVitals_Settings.enabled = not GearVitals_Settings.enabled
        if GearVitals_Settings.enabled then
            GV.UpdateAllSlots()
            print("|cff00ff00GearVitals:|r Enabled")
        else
            GV.HideAllOverlays()
            print("|cff00ff00GearVitals:|r Disabled")
        end
    elseif msg == "help" then
        print("|cff00ff00GearVitals 3.0 Commands:|r")
        print("  /gv - Open settings panel")
        print("  /gv toggle - Enable/disable overlays")
        print("  /gv help - Show this help")
    else
        GV.ToggleSettings()
    end
end
