-- GearVitals: overlay renderer. Works on any button-like frame; nothing here
-- knows about the Blizzard character frame. Use GV.AttachSlot to register a
-- button for a given inventory slot, then GV.RefreshSlot / GV.UpdateAllSlots.

local addonName, GV = ...

-- attachments[button] = { button, slotID, slotKey, opts, overlays = {}, info = nil }
local attachments = {}
GV.attachments = attachments

local BASE_CELL = 10 -- the settings were tuned for 40px slots (4 cells of 10px)

local function GetCellSize(button, opts)
    if opts.cellSize then return opts.cellSize end
    local w, h = button:GetSize()
    local size = math.min(w or 0, h or 0)
    if size <= 0 then size = 40 end
    return size / GV.GRID_SIZE
end

-- Span config lookup. Per-slot settings are keyed by the legacy slot key
-- (the Blizzard frame name) so existing saved variables keep working.
function GV.GetSpanConfig(slotKey)
    local settings = GearVitals_Settings
    if settings.mode == "perslot" and settings.slots[slotKey] then
        return settings.slots[slotKey].spans
    end
    return settings.global.spans
end

local function IsVerticalSpan(cells)
    if #cells < 2 then return false end
    local minRow, maxRow, minCol, maxCol = GV.GetSpanBounds(cells)
    return (maxCol - minCol + 1) == 1 and (maxRow - minRow + 1) >= 2
end

local function MakeVertical(text)
    local chars = {}
    for i = 1, #text do
        chars[#chars + 1] = text:sub(i, i)
    end
    return table.concat(chars, "\n")
end

local function AcquireOverlay(att, index)
    local overlay = att.overlays[index]
    if overlay then return overlay end
    local frame = CreateFrame("Frame", nil, att.button)
    frame:SetFrameLevel(att.button:GetFrameLevel() + 5)
    overlay = {
        frame = frame,
        icon = frame:CreateTexture(nil, "OVERLAY"),
        text = frame:CreateFontString(nil, "OVERLAY"),
    }
    att.overlays[index] = overlay
    return overlay
end

local function RenderSpan(att, overlay, span, cellSize, text, r, g, b, iconTexture)
    local settings = GearVitals_Settings
    local dataType = span.dataType
    local xOff, yOff, width, height = GV.GetSpanGeometry(span.cells, cellSize)

    local dtConfig = settings.dataTypeConfig[dataType] or {}
    local fontSize = dtConfig.fontSize or settings.baseFontSize or 9
    local cellCount = #span.cells
    if cellCount >= 4 then
        fontSize = fontSize + 2
    elseif cellCount == 1 then
        fontSize = math.max(5, fontSize - 4)
    elseif cellCount == 2 then
        fontSize = math.max(6, fontSize - 2)
    elseif cellCount == 3 then
        fontSize = math.max(6, fontSize - 1)
    end
    -- Scale with the slot so bigger buttons get proportionally bigger text
    fontSize = math.floor(fontSize * (cellSize / BASE_CELL) * (att.opts.fontScale or 1) + 0.5)

    overlay.frame:ClearAllPoints()
    overlay.frame:SetPoint("CENTER", att.button, "TOPLEFT", xOff, yOff)
    overlay.frame:SetSize(width, height)

    local isVertical = IsVerticalSpan(span.cells)
    local iconPos = dtConfig.iconPosition or "left"
    local iconSize = math.min(width, height) - 2

    overlay.icon:ClearAllPoints()
    if iconTexture then
        overlay.icon:SetTexture(iconTexture)
        if dataType == "quality" then
            overlay.icon:SetVertexColor(r, g, b, 1)
        else
            overlay.icon:SetVertexColor(1, 1, 1, 1)
        end
        overlay.icon:SetSize(iconSize, iconSize)
        if isVertical then
            if iconPos == "left" or iconPos == "above" then
                overlay.icon:SetPoint("TOP", overlay.frame, "TOP", 0, 0)
            else
                overlay.icon:SetPoint("BOTTOM", overlay.frame, "BOTTOM", 0, 0)
            end
        elseif iconPos == "left" then
            overlay.icon:SetPoint("LEFT", overlay.frame, "LEFT", 0, 0)
        elseif iconPos == "right" then
            overlay.icon:SetPoint("RIGHT", overlay.frame, "RIGHT", 0, 0)
        elseif iconPos == "above" then
            overlay.icon:SetPoint("TOP", overlay.frame, "TOP", 0, 0)
        else
            overlay.icon:SetPoint("BOTTOM", overlay.frame, "BOTTOM", 0, 0)
        end
        overlay.icon:Show()
    else
        overlay.icon:Hide()
    end

    overlay.text:SetFont(STANDARD_TEXT_FONT, fontSize, "OUTLINE")
    overlay.text:SetTextColor(r, g, b)
    overlay.text:SetWidth(0)
    overlay.text:SetHeight(0)
    overlay.text:ClearAllPoints()
    if iconTexture then
        if isVertical then
            if iconPos == "left" or iconPos == "above" then
                overlay.text:SetPoint("TOP", overlay.icon, "BOTTOM", 0, -1)
            else
                overlay.text:SetPoint("BOTTOM", overlay.icon, "TOP", 0, 1)
            end
        elseif iconPos == "left" then
            overlay.text:SetPoint("LEFT", overlay.icon, "RIGHT", 2, 0)
        elseif iconPos == "right" then
            overlay.text:SetPoint("RIGHT", overlay.icon, "LEFT", -2, 0)
        elseif iconPos == "above" then
            overlay.text:SetPoint("TOP", overlay.icon, "BOTTOM", 0, -1)
        else
            overlay.text:SetPoint("BOTTOM", overlay.icon, "TOP", 0, 1)
        end
    else
        overlay.text:SetPoint("CENTER", overlay.frame, "CENTER", 0, 0)
    end
    overlay.text:SetText(isVertical and MakeVertical(text) or text)
    overlay.frame:Show()
end

-- Extra info shown beside the button (the "external info" feature).
local function AcquireInfo(att)
    if att.info then return att.info end
    local frame = CreateFrame("Frame", nil, att.button)
    frame:SetSize(60, 20)
    local icon = frame:CreateTexture(nil, "OVERLAY")
    icon:SetSize(12, 12)
    icon:SetPoint("LEFT", frame, "LEFT", 0, 0)
    local text = frame:CreateFontString(nil, "OVERLAY")
    text:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
    att.info = { frame = frame, icon = icon, text = text }
    return att.info
end

local function RenderInfo(att)
    local settings = GearVitals_Settings
    local position = att.opts.infoPosition
    local enabled = settings.externalInfo and settings.externalInfo.enabled
    if att.opts.forceInfo ~= nil then enabled = att.opts.forceInfo end
    local dataType = (settings.externalInfo and settings.externalInfo.dataType) or "none"

    if not position or not enabled or dataType == "none" then
        if att.info then att.info.frame:Hide() end
        return
    end

    local info = AcquireInfo(att)
    local offset = att.opts.infoOffset or 0
    info.frame:ClearAllPoints()
    if position == "right" then
        info.frame:SetPoint("LEFT", att.button, "RIGHT", offset, 0)
    elseif position == "left" then
        info.frame:SetPoint("RIGHT", att.button, "LEFT", -offset, 0)
    elseif position == "above" then
        info.frame:SetPoint("BOTTOM", att.button, "TOP", 0, offset)
    else
        info.frame:SetPoint("TOP", att.button, "BOTTOM", 0, -offset)
    end
    info.frame:Show()

    local text, r, g, b, iconTexture = GV.GetDataForType(dataType, att.slotID)
    if not text then
        info.text:SetText("")
        info.icon:Hide()
        return
    end
    info.text:SetText(text)
    info.text:SetTextColor(r or 1, g or 1, b or 1)
    info.text:ClearAllPoints()
    if iconTexture then
        info.icon:SetTexture(iconTexture)
        if dataType == "quality" then
            info.icon:SetVertexColor(r, g, b, 1)
        else
            info.icon:SetVertexColor(1, 1, 1, 1)
        end
        info.icon:Show()
        info.text:SetPoint("LEFT", info.icon, "RIGHT", 2, 0)
    else
        info.icon:Hide()
        info.text:SetPoint("CENTER", info.frame, "CENTER", 0, 0)
    end
end

local function HideAttachment(att)
    for _, overlay in pairs(att.overlays) do
        overlay.frame:Hide()
    end
    if att.info then att.info.frame:Hide() end
end

-- Public: attach GearVitals overlays to a button for the given inventory slot.
-- opts (all optional):
--   slotKey      settings key for per-slot layouts (defaults to the Blizzard slot name)
--   cellSize     override the grid cell size (defaults to button size / 4)
--   fontScale    multiply computed font sizes
--   infoPosition "left" | "right" | "above" | "below" for the extra info line
--   infoOffset   gap between the button and the extra info line
--   forceInfo    true/false to override the global extra-info toggle
function GV.AttachSlot(button, slotID, opts)
    if not button or not slotID then return nil end
    local att = attachments[button]
    if not att then
        att = { button = button, overlays = {} }
        attachments[button] = att
    end
    att.slotID = slotID
    att.opts = opts or {}
    att.slotKey = att.opts.slotKey or GV.SLOT_FRAMES[slotID] or tostring(slotID)
    GV.RefreshSlot(button)
    return att
end

function GV.DetachSlot(button)
    local att = attachments[button]
    if not att then return end
    HideAttachment(att)
    attachments[button] = nil
end

function GV.RefreshSlot(button)
    local att = attachments[button]
    if not att then return end
    if not GearVitals_Settings.enabled or not att.button:IsVisible() then
        HideAttachment(att)
        return
    end

    for _, overlay in pairs(att.overlays) do
        overlay.frame:Hide()
    end

    local spans = GV.GetSpanConfig(att.slotKey)
    if spans then
        local cellSize = GetCellSize(att.button, att.opts)
        local index = 0
        for _, span in ipairs(spans) do
            if span.dataType and span.dataType ~= "none" then
                local text, r, g, b, iconTexture = GV.GetDataForType(span.dataType, att.slotID)
                if text then
                    index = index + 1
                    RenderSpan(att, AcquireOverlay(att, index), span, cellSize, text, r, g, b, iconTexture)
                end
            end
        end
    end

    RenderInfo(att)
end

function GV.RefreshOwner(ownerButtons)
    for _, button in ipairs(ownerButtons) do
        GV.RefreshSlot(button)
    end
end

function GV.UpdateAllSlots()
    for button in pairs(attachments) do
        GV.RefreshSlot(button)
    end
end

function GV.HideAllOverlays()
    for _, att in pairs(attachments) do
        HideAttachment(att)
    end
end

function GV.UpdateFontSize()
    GV.UpdateAllSlots()
end

function GV.InitOverlays()
    -- kept for backwards compatibility; attachments are created lazily
end
