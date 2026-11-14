-- GearVitals 4.0 - Customizable gear slot overlays with 4x4 grid layout
-- Core: saved variables, migration, events, slash commands.

local addonName, GV = ...

local frame = CreateFrame("Frame")
local initialized = false

-- Migrate from v1 (simple enabled flag) or v2 (5 position system) to v3+ (span-based 4x4 grid)
local function MigrateSettings()
    local s = GearVitals_Settings

    -- v1: only has enabled field
    if s and s.enabled ~= nil and not s.mode and not s.fontSize and not s.baseFontSize then
        local wasEnabled = s.enabled
        GearVitals_Settings = GV.DeepCopy(GV.DEFAULTS)
        GearVitals_Settings.enabled = wasEnabled
        return
    end

    -- v2: has mode, fontSize, and position keys in global
    if s and s.mode and s.fontSize and s.global then
        if s.global.topLeft or s.global.top or s.global.topRight or s.global.bottom or s.global.center then
            local positionToCells = {
                topLeft  = {1},
                top      = {2, 3},
                topRight = {4},
                center   = {6, 7, 10, 11},
                bottom   = {14, 15},
            }
            local function convert(config)
                local spans = {}
                for pos, dataType in pairs(config) do
                    if positionToCells[pos] and dataType ~= "none" then
                        table.insert(spans, { cells = positionToCells[pos], dataType = dataType })
                    end
                end
                return spans
            end

            local wasEnabled, oldMode, oldFontSize, oldSlots = s.enabled, s.mode, s.fontSize, s.slots
            GearVitals_Settings = GV.DeepCopy(GV.DEFAULTS)
            GearVitals_Settings.enabled = wasEnabled
            GearVitals_Settings.mode = oldMode
            GearVitals_Settings.baseFontSize = oldFontSize
            GearVitals_Settings.global.spans = convert(s.global)
            if oldSlots then
                for slotName, slotConfig in pairs(oldSlots) do
                    local spans = convert(slotConfig)
                    if #spans > 0 then
                        GearVitals_Settings.slots[slotName] = { spans = spans }
                    end
                end
            end
        end
    end
end

frame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        if ... == addonName then
            if not GearVitals_Settings then
                GearVitals_Settings = GV.DeepCopy(GV.DEFAULTS)
            end
            MigrateSettings()
            GV.EnsureDefaults(GearVitals_Settings, GV.DEFAULTS)
            self:UnregisterEvent("ADDON_LOADED")
        end

    elseif event == "PLAYER_ENTERING_WORLD" and not initialized then
        initialized = true
        GV.AttachBlizzardCharacterFrame()
        self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        self:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
        self:RegisterEvent("SOCKET_INFO_UPDATE")

    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        C_Timer.After(0.1, GV.UpdateAllSlots)

    elseif event == "UPDATE_INVENTORY_DURABILITY" or event == "SOCKET_INFO_UPDATE" then
        GV.UpdateAllSlots()
    end
end)

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")

SLASH_GEARVITALS1 = "/gearvitals"
SLASH_GEARVITALS2 = "/gv"

SlashCmdList["GEARVITALS"] = function(msg)
    msg = strtrim(msg):lower()
    if msg == "toggle" then
        GearVitals_Settings.enabled = not GearVitals_Settings.enabled
        GV.UpdateAllSlots()
        print("|cff00ff00GearVitals:|r " .. (GearVitals_Settings.enabled and "Enabled" or "Disabled"))
    elseif msg == "help" then
        print("|cff00ff00GearVitals Commands:|r")
        print("  /gv - Open settings panel")
        print("  /gv toggle - Enable/disable overlays")
        print("  /gv help - Show this help")
    else
        GV.ToggleSettings()
    end
end
