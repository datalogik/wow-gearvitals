local addonName, GV = ...

-- 4x4 Grid: 16 cells per slot
-- Cell numbering:
--  1  2  3  4
--  5  6  7  8
--  9 10 11 12
-- 13 14 15 16

GV.GRID_SIZE = 4
GV.CELL_COUNT = 16

-- Cell anchors: { point, relPoint, xOff, yOff }
-- Assuming ~40x40 slot, each cell is ~10x10
GV.CELL_ANCHORS = {
    [1]  = { "TOPLEFT",     "TOPLEFT",      0,   0 },
    [2]  = { "TOPLEFT",     "TOPLEFT",     10,   0 },
    [3]  = { "TOPLEFT",     "TOPLEFT",     20,   0 },
    [4]  = { "TOPLEFT",     "TOPLEFT",     30,   0 },
    [5]  = { "TOPLEFT",     "TOPLEFT",      0, -10 },
    [6]  = { "TOPLEFT",     "TOPLEFT",     10, -10 },
    [7]  = { "TOPLEFT",     "TOPLEFT",     20, -10 },
    [8]  = { "TOPLEFT",     "TOPLEFT",     30, -10 },
    [9]  = { "TOPLEFT",     "TOPLEFT",      0, -20 },
    [10] = { "TOPLEFT",     "TOPLEFT",     10, -20 },
    [11] = { "TOPLEFT",     "TOPLEFT",     20, -20 },
    [12] = { "TOPLEFT",     "TOPLEFT",     30, -20 },
    [13] = { "TOPLEFT",     "TOPLEFT",      0, -30 },
    [14] = { "TOPLEFT",     "TOPLEFT",     10, -30 },
    [15] = { "TOPLEFT",     "TOPLEFT",     20, -30 },
    [16] = { "TOPLEFT",     "TOPLEFT",     30, -30 },
}

-- Data types available
GV.DATA_TYPES = {
    "none",
    "ilvl",
    "durability",
    "sockets",
    "enchant",
    "upgrade",
    "quality",
    "tertiary",
    "mainStat",
    "bindType",
    "crafted",
}

GV.DATA_TYPE_LABELS = {
    none       = "None",
    ilvl       = "Item Level",
    durability = "Durability",
    sockets    = "Gem Sockets",
    enchant    = "Enchant Status",
    upgrade    = "Upgrade Level",
    quality    = "Item Quality",
    tertiary   = "Tertiary Stats",
    mainStat   = "Main Stat",
    bindType   = "Bind Type",
    crafted    = "Crafted Quality",
}

-- Default colors for data types (used in preview borders)
GV.DATA_TYPE_COLORS = {
    none       = { 0.3, 0.3, 0.3 },
    ilvl       = { 1.0, 1.0, 0.0 },
    durability = { 0.0, 1.0, 0.0 },
    sockets    = { 0.5, 0.5, 1.0 },
    enchant    = { 1.0, 0.5, 1.0 },
    upgrade    = { 1.0, 0.6, 0.0 },
    quality    = { 0.8, 0.8, 0.8 },
    tertiary   = { 0.0, 1.0, 1.0 },
    mainStat   = { 1.0, 0.8, 0.6 },
    bindType   = { 0.6, 0.4, 0.2 },
    crafted    = { 1.0, 0.8, 0.0 },
}

-- Icon position options
GV.ICON_POSITIONS = { "left", "right", "above", "below" }

GV.ICON_POSITION_LABELS = {
    left  = "Left of Text",
    right = "Right of Text",
    above = "Above Text",
    below = "Below Text",
}

-- Slot ID -> frame name (slot 4 = shirt, skipped)
GV.SLOT_FRAMES = {
    [1]  = "CharacterHeadSlot",
    [2]  = "CharacterNeckSlot",
    [3]  = "CharacterShoulderSlot",
    [5]  = "CharacterChestSlot",
    [6]  = "CharacterWaistSlot",
    [7]  = "CharacterLegsSlot",
    [8]  = "CharacterFeetSlot",
    [9]  = "CharacterWristSlot",
    [10] = "CharacterHandsSlot",
    [11] = "CharacterFinger0Slot",
    [12] = "CharacterFinger1Slot",
    [13] = "CharacterTrinket0Slot",
    [14] = "CharacterTrinket1Slot",
    [15] = "CharacterBackSlot",
    [16] = "CharacterMainHandSlot",
    [17] = "CharacterSecondaryHandSlot",
}

-- Frame name -> friendly label
GV.SLOT_LABELS = {
    CharacterHeadSlot          = "Head",
    CharacterNeckSlot          = "Neck",
    CharacterShoulderSlot      = "Shoulder",
    CharacterChestSlot         = "Chest",
    CharacterWaistSlot         = "Waist",
    CharacterLegsSlot          = "Legs",
    CharacterFeetSlot          = "Feet",
    CharacterWristSlot         = "Wrist",
    CharacterHandsSlot         = "Hands",
    CharacterFinger0Slot       = "Ring 1",
    CharacterFinger1Slot       = "Ring 2",
    CharacterTrinket0Slot      = "Trinket 1",
    CharacterTrinket1Slot      = "Trinket 2",
    CharacterBackSlot          = "Back",
    CharacterMainHandSlot      = "Main Hand",
    CharacterSecondaryHandSlot = "Off Hand",
}

-- Ordered list for the per-slot dropdown
GV.SLOT_ORDER = {
    "CharacterHeadSlot",
    "CharacterNeckSlot",
    "CharacterShoulderSlot",
    "CharacterBackSlot",
    "CharacterChestSlot",
    "CharacterWristSlot",
    "CharacterHandsSlot",
    "CharacterWaistSlot",
    "CharacterLegsSlot",
    "CharacterFeetSlot",
    "CharacterFinger0Slot",
    "CharacterFinger1Slot",
    "CharacterTrinket0Slot",
    "CharacterTrinket1Slot",
    "CharacterMainHandSlot",
    "CharacterSecondaryHandSlot",
}

-- External info position mapping (where to show extra info relative to slot)
GV.EXTERNAL_INFO_POSITIONS = {
    CharacterHeadSlot          = "right",
    CharacterNeckSlot          = "right",
    CharacterShoulderSlot      = "right",
    CharacterBackSlot          = "right",
    CharacterChestSlot         = "right",
    CharacterWristSlot         = "right",
    CharacterWaistSlot         = "left",
    CharacterLegsSlot          = "left",
    CharacterFeetSlot          = "left",
    CharacterHandsSlot         = "left",
    CharacterFinger0Slot       = "left",
    CharacterFinger1Slot       = "left",
    CharacterTrinket0Slot      = "left",
    CharacterTrinket1Slot      = "left",
    CharacterMainHandSlot      = "above",
    CharacterSecondaryHandSlot = "above",
}

-- Default settings (v3.0 schema)
GV.DEFAULTS = {
    enabled = true,
    mode = "global",
    baseFontSize = 9,

    -- External info display
    externalInfo = {
        enabled = false,
        dataType = "enchant",  -- Single global data type for all slots
    },

    -- Per-data-type configuration
    dataTypeConfig = {
        ilvl       = { fontSize = nil, iconPosition = "left" },
        durability = { fontSize = nil, iconPosition = "left" },
        sockets    = { fontSize = nil, iconPosition = "left" },
        enchant    = { fontSize = nil, iconPosition = "left" },
        upgrade    = { fontSize = nil, iconPosition = "left" },
        quality    = { fontSize = nil, iconPosition = "left" },
        tertiary   = { fontSize = nil, iconPosition = "left" },
        mainStat   = { fontSize = nil, iconPosition = "left" },
        bindType   = { fontSize = nil, iconPosition = "left" },
        crafted    = { fontSize = nil, iconPosition = "left" },
    },

    global = {
        spans = {
            -- Default: ilvl in center 2x2, durability top-center
            { cells = {6, 7, 10, 11}, dataType = "ilvl" },
            { cells = {2, 3}, dataType = "durability" },
        }
    },

    slots = {},
}

-- Deep copy a table
function GV.DeepCopy(src)
    if type(src) ~= "table" then return src end
    local copy = {}
    for k, v in pairs(src) do
        copy[k] = GV.DeepCopy(v)
    end
    return copy
end

-- Ensure all default keys exist in a settings table
function GV.EnsureDefaults(settings, defaults)
    for k, v in pairs(defaults) do
        if settings[k] == nil then
            settings[k] = GV.DeepCopy(v)
        elseif type(v) == "table" and type(settings[k]) == "table" then
            -- Don't recursively apply defaults to 'spans' arrays
            -- An empty spans array {} is valid and should not be replaced
            if k ~= "spans" then
                GV.EnsureDefaults(settings[k], v)
            end
        end
    end
end

-- Check if a cell is in a span's cell list
function GV.SpanContainsCell(span, cellNum)
    for _, cell in ipairs(span.cells) do
        if cell == cellNum then return true end
    end
    return false
end

-- Remove cells from all spans (used when creating new span to prevent overlap)
function GV.RemoveCellsFromSpans(spans, cellsToRemove)
    local cellSet = {}
    for _, cell in ipairs(cellsToRemove) do
        cellSet[cell] = true
    end

    for i = #spans, 1, -1 do
        local span = spans[i]
        local newCells = {}
        for _, cell in ipairs(span.cells) do
            if not cellSet[cell] then
                table.insert(newCells, cell)
            end
        end
        if #newCells == 0 then
            table.remove(spans, i)
        else
            span.cells = newCells
        end
    end
end

-- Calculate bounding box for a span's cells (returns minRow, maxRow, minCol, maxCol)
function GV.GetSpanBounds(cells)
    local minRow, maxRow = 4, 1
    local minCol, maxCol = 4, 1

    for _, cellNum in ipairs(cells) do
        local row = math.ceil(cellNum / 4)
        local col = ((cellNum - 1) % 4) + 1
        minRow = math.min(minRow, row)
        maxRow = math.max(maxRow, row)
        minCol = math.min(minCol, col)
        maxCol = math.max(maxCol, col)
    end

    return minRow, maxRow, minCol, maxCol
end

-- Calculate center point and size for a span
function GV.GetSpanGeometry(cells)
    local minRow, maxRow, minCol, maxCol = GV.GetSpanBounds(cells)

    local centerRow = (minRow + maxRow) / 2
    local centerCol = (minCol + maxCol) / 2

    local width = (maxCol - minCol + 1) * 10
    local height = (maxRow - minRow + 1) * 10

    -- Convert center to offset from TOPLEFT with 1px padding to prevent overlap
    local xOff = (centerCol - 0.5) * 10
    local yOff = -(centerRow - 0.5) * 10

    -- Reduce effective width/height by 2px (1px padding on each side)
    width = math.max(8, width - 2)
    height = math.max(8, height - 2)

    return xOff, yOff, width, height
end
