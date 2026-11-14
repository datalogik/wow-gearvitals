-- GearVitals public API. Other addons reach it through the global table
-- `GearVitals`. Load order: list GearVitals under OptionalDeps in your TOC.
--
--   GearVitals.AttachSlot(button, slotID, opts)  -> attachment table
--   GearVitals.DetachSlot(button)
--   GearVitals.RefreshSlot(button)
--   GearVitals.RefreshAll()
--   GearVitals.GetSlotData(dataType, slotID)     -> text, r, g, b, icon
--   GearVitals.GetDurabilityColor(pct)           -> r, g, b
--   GearVitals.RegisterDataType(key, label, color, fetcher)
--   GearVitals.GetDataTypes()                    -> array of keys (do not modify)
--   GearVitals.GetDataTypeLabel(key)
--   GearVitals.OpenSettings()
--   GearVitals.IsEnabled()
--   GearVitals.VERSION
--
-- See GV.AttachSlot in Overlay.lua for the opts fields.

local addonName, GV = ...

local API = {}
API.VERSION = 4

API.AttachSlot = function(button, slotID, opts) return GV.AttachSlot(button, slotID, opts) end
API.DetachSlot = function(button) return GV.DetachSlot(button) end
API.RefreshSlot = function(button) return GV.RefreshSlot(button) end
API.RefreshAll = function() return GV.UpdateAllSlots() end
API.GetSlotData = function(dataType, slotID) return GV.GetDataForType(dataType, slotID) end
API.GetDurabilityColor = function(pct) return GV.GetDurabilityColor(pct) end
API.RegisterDataType = function(key, label, color, fetcher) return GV.RegisterDataType(key, label, color, fetcher) end
API.GetDataTypes = function() return GV.DATA_TYPES end
API.GetDataTypeLabel = function(key) return GV.DATA_TYPE_LABELS[key] or key end
API.OpenSettings = function() return GV.ShowSettings() end
API.IsEnabled = function() return GearVitals_Settings and GearVitals_Settings.enabled or false end

_G.GearVitals = API
GV.API = API
