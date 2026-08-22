local addonName, GV = ...

local panel = nil
local selectedSlot = nil
local selectedCells = {} -- Currently selected cells in preview
local isDragging = false
local stagingSettings = nil -- Temporary copy of settings for editing

-- Forward declarations
local ClearSelection, RefreshSettingsPanel, InitStagingSettings

local function GetCurrentEditConfig()
    if not stagingSettings then
        InitStagingSettings()
    end
    local settings = stagingSettings
    if settings.mode == "perslot" and selectedSlot then
        if not settings.slots[selectedSlot] then
            settings.slots[selectedSlot] = { spans = GV.DeepCopy(settings.global.spans) }
        end
        return settings.slots[selectedSlot].spans
    end
    return settings.global.spans
end

local function SaveSettings()
    -- Copy staging settings to actual settings
    GearVitals_Settings = GV.DeepCopy(stagingSettings)
    GV.UpdateAllSlots()

    -- Update external info toggle button text
    local btn = _G["GearVitalsExternalInfoToggle"]
    if btn then
        if GearVitals_Settings.externalInfo and GearVitals_Settings.externalInfo.enabled then
            btn:SetText("Extra Info: On")
        else
            btn:SetText("Extra Info: Off")
        end
    end

    print("|cff00ff00GearVitals:|r Settings saved")
end

local function CancelSettings()
    -- Discard staging changes
    stagingSettings = GV.DeepCopy(GearVitals_Settings)
    selectedSlot = nil
    ClearSelection()
    RefreshSettingsPanel()
    print("|cff00ff00GearVitals:|r Changes cancelled")
end

InitStagingSettings = function()
    stagingSettings = GV.DeepCopy(GearVitals_Settings)
end

local function RefreshPreview()
    if not panel or not panel.gridCells then return end

    -- Reset all cells to default (unassigned)
    for cellNum, btn in pairs(panel.gridCells) do
        btn.border:SetColorTexture(0.3, 0.3, 0.3, 0.6)
        btn.label:SetText("")
        btn.assignedSpan = nil
    end

    -- Color cells based on their assigned span
    local spans = GetCurrentEditConfig()
    for spanIdx, span in ipairs(spans) do
        local dataType = span.dataType
        local color = GV.DATA_TYPE_COLORS[dataType] or {0.5, 0.5, 0.5}
        for _, cellNum in ipairs(span.cells) do
            local btn = panel.gridCells[cellNum]
            if btn then
                btn.border:SetColorTexture(color[1], color[2], color[3], 0.8)
                btn.assignedSpan = spanIdx
                -- Show abbreviated label on first cell of span only
                if cellNum == span.cells[1] then
                    local label = GV.DATA_TYPE_LABELS[dataType] or ""
                    btn.label:SetText(label:sub(1, 3))
                end
            end
        end
    end

    -- Highlight selected cells
    for cellNum, _ in pairs(selectedCells) do
        local btn = panel.gridCells[cellNum]
        if btn then
            btn.selection:Show()
        else
            if btn then btn.selection:Hide() end
        end
    end
end

ClearSelection = function()
    selectedCells = {}
    if panel and panel.gridCells then
        for _, btn in pairs(panel.gridCells) do
            btn.selection:Hide()
        end
    end
end

local function SelectCell(cellNum)
    selectedCells[cellNum] = true
    if panel.gridCells[cellNum] then
        panel.gridCells[cellNum].selection:Show()
    end
end

local function AssignSelectionToDataType(dataType)
    if not next(selectedCells) then return end

    local spans = GetCurrentEditConfig()
    local cellList = {}
    for cellNum in pairs(selectedCells) do
        table.insert(cellList, cellNum)
    end
    table.sort(cellList)

    -- Remove these cells from existing spans (prevent overlap)
    GV.RemoveCellsFromSpans(spans, cellList)

    -- Add new span
    if dataType ~= "none" then
        table.insert(spans, { cells = cellList, dataType = dataType })
    end

    ClearSelection()
    RefreshPreview()
end

local function DeleteSpan(spanIdx)
    local spans = GetCurrentEditConfig()
    table.remove(spans, spanIdx)
    RefreshPreview()
end

local function ShowAssignmentMenu(anchorFrame)
    MenuUtil.CreateContextMenu(anchorFrame, function(owner, rootDescription)
        for _, dataType in ipairs(GV.DATA_TYPES) do
            rootDescription:CreateButton(
                GV.DATA_TYPE_LABELS[dataType],
                function() AssignSelectionToDataType(dataType) end
            )
        end
    end)
end

local function ShowSpanContextMenu(spanIdx, anchorFrame)
    MenuUtil.CreateContextMenu(anchorFrame, function(owner, rootDescription)
        rootDescription:CreateButton("Delete Span", function() DeleteSpan(spanIdx) end)
    end)
end

RefreshSettingsPanel = function()
    if not panel then return end
    if not stagingSettings then
        InitStagingSettings()
    end
    local settings = stagingSettings

    panel.enableCheck:SetChecked(settings.enabled)
    panel.baseFontSizeBox:SetText(tostring(settings.baseFontSize))

    local isPerSlot = (settings.mode == "perslot")
    panel.slotDropdown:SetShown(isPerSlot)
    panel.slotLabel:SetShown(isPerSlot)
    panel.resetSlotBtn:SetShown(isPerSlot and selectedSlot ~= nil)

    RefreshPreview()
end

local function CreateSettingsPanel()
    local f = CreateFrame("Frame", "GearVitalsSettingsPanel", UIParent, "BackdropTemplate")
    f:SetSize(380, 720)
    f:SetPoint("CENTER")
    f:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 8, right = 8, top = 8, bottom = 8 },
    })
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetFrameStrata("DIALOG")
    tinsert(UISpecialFrames, "GearVitalsSettingsPanel")

    local yOff = -16

    ---------- Title ----------
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, yOff)
    title:SetText("GearVitals Settings")

    ---------- Close button ----------
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)

    yOff = yOff - 30

    ---------- Enable checkbox ----------
    local enableCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    enableCheck:SetPoint("TOPLEFT", 16, yOff)
    enableCheck:SetSize(26, 26)
    local enableLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    enableLabel:SetPoint("LEFT", enableCheck, "RIGHT", 4, 0)
    enableLabel:SetText("Enable Overlays")
    enableCheck:SetScript("OnClick", function(self)
        if not stagingSettings then InitStagingSettings() end
        stagingSettings.enabled = self:GetChecked()
    end)
    f.enableCheck = enableCheck

    yOff = yOff - 34

    ---------- Mode dropdown ----------
    local modeLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    modeLabel:SetPoint("TOPLEFT", 16, yOff)
    modeLabel:SetText("Mode:")

    local modeDropdown = CreateFrame("DropdownButton", nil, f, "WowStyle1DropdownTemplate")
    modeDropdown:SetPoint("LEFT", modeLabel, "RIGHT", 8, 0)
    modeDropdown:SetWidth(170)
    modeDropdown:SetupMenu(function(dropdown, rootDescription)
        if not stagingSettings then InitStagingSettings() end
        rootDescription:CreateRadio("Global (all slots)",
            function() return stagingSettings and stagingSettings.mode == "global" end,
            function()
                if not stagingSettings then InitStagingSettings() end
                stagingSettings.mode = "global"
                ClearSelection()
                RefreshSettingsPanel()
            end
        )
        rootDescription:CreateRadio("Per-Slot",
            function() return stagingSettings and stagingSettings.mode == "perslot" end,
            function()
                if not stagingSettings then InitStagingSettings() end
                stagingSettings.mode = "perslot"
                if not selectedSlot then
                    selectedSlot = GV.SLOT_ORDER[1]
                end
                ClearSelection()
                RefreshSettingsPanel()
            end
        )
    end)

    yOff = yOff - 36

    ---------- Slot selector dropdown ----------
    local slotLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    slotLabel:SetPoint("TOPLEFT", 16, yOff)
    slotLabel:SetText("Slot:")
    f.slotLabel = slotLabel

    local slotDropdown = CreateFrame("DropdownButton", nil, f, "WowStyle1DropdownTemplate")
    slotDropdown:SetPoint("LEFT", slotLabel, "RIGHT", 8, 0)
    slotDropdown:SetWidth(170)
    slotDropdown:SetupMenu(function(dropdown, rootDescription)
        if not stagingSettings then InitStagingSettings() end
        for _, frameName in ipairs(GV.SLOT_ORDER) do
            local label = GV.SLOT_LABELS[frameName]
            if stagingSettings and stagingSettings.slots[frameName] then
                label = label .. " *"
            end
            rootDescription:CreateRadio(label,
                function() return selectedSlot == frameName end,
                function()
                    selectedSlot = frameName
                    ClearSelection()
                    RefreshSettingsPanel()
                end
            )
        end
    end)
    f.slotDropdown = slotDropdown

    yOff = yOff - 36

    ---------- Base Font Size ----------
    local fontLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fontLabel:SetPoint("TOPLEFT", 16, yOff)
    fontLabel:SetText("Base Font:")

    local fontMinus = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    fontMinus:SetSize(24, 22)
    fontMinus:SetPoint("LEFT", fontLabel, "RIGHT", 8, 0)
    fontMinus:SetText("-")

    local fontSizeBox = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    fontSizeBox:SetSize(36, 22)
    fontSizeBox:SetPoint("LEFT", fontMinus, "RIGHT", 6, 0)
    fontSizeBox:SetAutoFocus(false)
    fontSizeBox:SetNumeric(true)
    fontSizeBox:SetMaxLetters(2)
    f.baseFontSizeBox = fontSizeBox

    local fontPlus = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    fontPlus:SetSize(24, 22)
    fontPlus:SetPoint("LEFT", fontSizeBox, "RIGHT", 6, 0)
    fontPlus:SetText("+")

    local function SetBaseFontSize(size)
        if not stagingSettings then InitStagingSettings() end
        size = math.max(6, math.min(24, size))
        stagingSettings.baseFontSize = size
        fontSizeBox:SetText(tostring(size))
        fontSizeBox:ClearFocus()
    end

    fontMinus:SetScript("OnClick", function()
        if not stagingSettings then InitStagingSettings() end
        SetBaseFontSize(stagingSettings.baseFontSize - 1)
    end)
    fontPlus:SetScript("OnClick", function()
        if not stagingSettings then InitStagingSettings() end
        SetBaseFontSize(stagingSettings.baseFontSize + 1)
    end)
    fontSizeBox:SetScript("OnEnterPressed", function(self)
        SetBaseFontSize(tonumber(self:GetText()) or 9)
    end)
    fontSizeBox:SetScript("OnEscapePressed", function(self)
        if not stagingSettings then InitStagingSettings() end
        self:SetText(tostring(stagingSettings.baseFontSize))
        self:ClearFocus()
    end)

    yOff = yOff - 36

    ---------- 4x4 Grid Preview ----------
    local previewTitle = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    previewTitle:SetPoint("TOPLEFT", 16, yOff)
    previewTitle:SetText("4x4 Grid Layout:")

    yOff = yOff - 20

    local previewInstructions = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    previewInstructions:SetPoint("TOPLEFT", 16, yOff)
    previewInstructions:SetText("Drag to select cells, right-click to assign")
    previewInstructions:SetTextColor(0.8, 0.8, 0.8)

    yOff = yOff - 18

    local preview = CreateFrame("Frame", nil, f, "BackdropTemplate")
    preview:SetSize(320, 320)
    preview:SetPoint("TOP", 0, yOff)
    preview:SetBackdrop({
        bgFile   = "Interface\\PaperDoll\\UI-Backpack-EmptySlot",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })

    -- Create 4x4 grid (16 cells)
    f.gridCells = {}
    local cellSize = 80
    for cellNum = 1, 16 do
        local row = math.ceil(cellNum / 4)
        local col = ((cellNum - 1) % 4) + 1
        local xPos = (col - 1) * cellSize
        local yPos = -(row - 1) * cellSize

        local cell = CreateFrame("Button", nil, preview)
        cell:SetSize(cellSize, cellSize)
        cell:SetPoint("TOPLEFT", preview, "TOPLEFT", xPos, yPos)

        -- Border (colored by data type)
        local border = cell:CreateTexture(nil, "BACKGROUND")
        border:SetAllPoints()
        border:SetColorTexture(0.3, 0.3, 0.3, 0.6)
        cell.border = border

        -- Inner bg
        local bg = cell:CreateTexture(nil, "BORDER")
        bg:SetPoint("TOPLEFT", 2, -2)
        bg:SetPoint("BOTTOMRIGHT", -2, 2)
        bg:SetColorTexture(0.1, 0.1, 0.1, 0.9)

        -- Selection highlight
        local selection = cell:CreateTexture(nil, "ARTWORK")
        selection:SetAllPoints(bg)
        selection:SetColorTexture(1, 1, 1, 0.4)
        selection:Hide()
        cell.selection = selection

        -- Label (shows data type abbreviation)
        local label = cell:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        label:SetPoint("CENTER")
        label:SetTextColor(1, 1, 1)
        cell.label = label

        -- Cell number (small, top-left corner for debugging)
        local numLabel = cell:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        numLabel:SetPoint("TOPLEFT", 4, -4)
        numLabel:SetText(tostring(cellNum))
        numLabel:SetTextColor(0.5, 0.5, 0.5)
        numLabel:SetFont(STANDARD_TEXT_FONT, 8)

        cell.cellNum = cellNum

        -- Mouse handlers for drag selection
        cell:SetScript("OnMouseDown", function(self, button)
            if button == "LeftButton" then
                isDragging = true
                ClearSelection()
                SelectCell(cellNum)
            end
        end)

        cell:SetScript("OnEnter", function(self)
            if isDragging then
                SelectCell(cellNum)
            end
            -- Show tooltip if this cell is part of a span
            if self.assignedSpan then
                local spans = GetCurrentEditConfig()
                local span = spans[self.assignedSpan]
                if span then
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetText(GV.DATA_TYPE_LABELS[span.dataType] or "Unknown")
                    GameTooltip:AddLine("Right-click to delete span", 0.7, 0.7, 0.7)
                    GameTooltip:Show()
                end
            end
        end)

        cell:SetScript("OnLeave", function(self)
            GameTooltip_Hide()
        end)

        cell:SetScript("OnMouseUp", function(self, button)
            if button == "LeftButton" then
                isDragging = false
            elseif button == "RightButton" then
                -- Right-click: either delete span or assign selection
                if self.assignedSpan then
                    ShowSpanContextMenu(self.assignedSpan, self)
                elseif next(selectedCells) then
                    ShowAssignmentMenu(self)
                end
            end
        end)

        f.gridCells[cellNum] = cell
    end

    -- Stop dragging when mouse leaves preview
    preview:SetScript("OnMouseUp", function()
        isDragging = false
    end)

    yOff = yOff - 340

    ---------- External Info Configuration ----------
    local extInfoLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    extInfoLabel:SetPoint("TOPLEFT", 16, yOff)
    extInfoLabel:SetText("External Info (global):")

    local extInfoDropdown = CreateFrame("DropdownButton", nil, f, "WowStyle1DropdownTemplate")
    extInfoDropdown:SetPoint("LEFT", extInfoLabel, "RIGHT", 8, 0)
    extInfoDropdown:SetWidth(170)
    extInfoDropdown:SetupMenu(function(dropdown, rootDescription)
        if not stagingSettings then InitStagingSettings() end
        if not stagingSettings.externalInfo then
            stagingSettings.externalInfo = GV.DeepCopy(GV.DEFAULTS.externalInfo)
        end

        for _, dataType in ipairs(GV.DATA_TYPES) do
            local label = GV.DATA_TYPE_LABELS[dataType]
            rootDescription:CreateRadio(label,
                function()
                    return stagingSettings.externalInfo.dataType == dataType
                end,
                function()
                    stagingSettings.externalInfo.dataType = dataType
                end
            )
        end
    end)

    yOff = yOff - 36

    ---------- LEFT SIDE BUTTONS ----------
    local leftYOff = yOff

    ---------- Assign Selection Button ----------
    local assignBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    assignBtn:SetSize(160, 26)
    assignBtn:SetPoint("TOPLEFT", 16, leftYOff)
    assignBtn:SetText("Assign Selection...")
    assignBtn:SetScript("OnClick", function(self)
        if next(selectedCells) then
            ShowAssignmentMenu(self)
        end
    end)

    leftYOff = leftYOff - 32

    ---------- Clear Selection Button ----------
    local clearSelBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    clearSelBtn:SetSize(160, 26)
    clearSelBtn:SetPoint("TOPLEFT", 16, leftYOff)
    clearSelBtn:SetText("Clear Selection")
    clearSelBtn:SetScript("OnClick", function()
        ClearSelection()
    end)

    leftYOff = leftYOff - 36

    ---------- Reset to Defaults ----------
    local resetBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    resetBtn:SetSize(160, 26)
    resetBtn:SetPoint("TOPLEFT", 16, leftYOff)
    resetBtn:SetText("Reset to Defaults")
    resetBtn:SetScript("OnClick", function()
        if not stagingSettings then InitStagingSettings() end
        stagingSettings.global.spans = GV.DeepCopy(GV.DEFAULTS.global.spans)
        stagingSettings.baseFontSize = GV.DEFAULTS.baseFontSize
        stagingSettings.dataTypeConfig = GV.DeepCopy(GV.DEFAULTS.dataTypeConfig)
        stagingSettings.slots = {}
        ClearSelection()
        RefreshSettingsPanel()
    end)

    leftYOff = leftYOff - 32

    ---------- Reset Slot ----------
    local resetSlotBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    resetSlotBtn:SetSize(160, 26)
    resetSlotBtn:SetPoint("TOPLEFT", 16, leftYOff)
    resetSlotBtn:SetText("Reset Slot to Global")
    resetSlotBtn:Hide()  -- Hidden by default, shown only in per-slot mode
    resetSlotBtn:SetScript("OnClick", function()
        if not stagingSettings then InitStagingSettings() end
        if selectedSlot then
            stagingSettings.slots[selectedSlot] = nil
            ClearSelection()
            RefreshSettingsPanel()
        end
    end)
    f.resetSlotBtn = resetSlotBtn

    ---------- RIGHT SIDE BUTTONS ----------
    local rightYOff = yOff

    ---------- Save Button ----------
    local saveBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    saveBtn:SetSize(160, 28)
    saveBtn:SetPoint("TOPRIGHT", -16, rightYOff)
    saveBtn:SetText("Save")
    saveBtn:SetScript("OnClick", function()
        SaveSettings()
    end)

    rightYOff = rightYOff - 34

    ---------- Cancel Button ----------
    local cancelBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    cancelBtn:SetSize(160, 28)
    cancelBtn:SetPoint("TOPRIGHT", -16, rightYOff)
    cancelBtn:SetText("Cancel")
    cancelBtn:SetScript("OnClick", function()
        CancelSettings()
        f:Hide()
    end)

    f:Hide()
    panel = f
    return f
end

function GV.ToggleSettings()
    if not panel then CreateSettingsPanel() end
    if panel:IsShown() then
        panel:Hide()
    else
        GV.ShowSettings()
    end
end

function GV.ShowSettings()
    if not panel then CreateSettingsPanel() end
    InitStagingSettings()
    ClearSelection()
    RefreshSettingsPanel()
    panel:Show()
end
