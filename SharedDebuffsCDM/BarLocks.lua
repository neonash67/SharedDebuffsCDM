if EUI_CLIENT_BLOCKED then return end
local _, S = ...
local E = EllesmereUI

local unavailable = "To edit this setting, set Track Aura From to CDM Default."
local thresholds = {
    ["Enable Stack Threshold"] = "toggle",
    ["Stack Threshold"] = "slider",
}
local unsupportedCogs = {
    ["Icon Settings"] = "Show Icon",
    ["Corner Radius"] = "Border Size",
    ["Border Options"] = "Border Texture",
}

local function copy(source)
    local result = {}
    for k, v in pairs(source) do result[k] = v end
    return result
end

local function value(option)
    if type(option) == "function" then return option() end
    return option
end

local function guard(action, blocked)
    if not action then return end
    return function(...)
        if not blocked() then return action(...) end
    end
end

local function gradientSpec(picker, blocked)
    local result = copy(picker)
    result.setEnabled = guard(picker.setEnabled, blocked)
    result.setDir = guard(picker.setDir, blocked)
    result.setStart = guard(picker.setStart, blocked)
    for _, key in ipairs({"startModes", "endModes"}) do
        local items = picker[key]
        if items then
            local modes = copy(items)
            modes.clear = guard(items.clear, blocked)
            for index, item in ipairs(items) do
                modes[index] = copy(item)
                modes[index].set = guard(item.set, blocked)
            end
            result[key] = modes
        end
    end
    return result
end

-- Give the native constructors their usual disabled configuration. Their
-- refresh callbacks handle the first selection lookup and pooled rebuilds.
local function disable(spec, blocked, fallback)
    local result = copy(spec)
    local nativeTip = spec.disabledTooltip ~= nil and spec or fallback or spec
    result.disabled = function() return blocked() or value(spec.disabled) end
    result.disabledTooltip = function()
        if blocked() then return unavailable end
        return value(nativeTip.disabledTooltip)
    end
    result.rawTooltip = function() return blocked() or value(nativeTip.rawTooltip) end
    result.requireState = nativeTip.requireState
    result.setValue = guard(spec.setValue, blocked)
    result.set = guard(spec.set, blocked)
    result.onClick = guard(spec.onClick, blocked)
    result.show = guard(spec.show, blocked)
    if spec.gradientPicker then result.gradientPicker = gradientSpec(spec.gradientPicker, blocked) end
    return result
end

local function slot(region, name)
    return region and region._cfg and region._cfg.text == name
end

local function borderTexture(cfg, locked)
    local result = copy(cfg)
    result.disabledValues = function(key)
        if locked() and key ~= "solid" then return E.L(unavailable) end
        if cfg.disabledValues then return cfg.disabledValues(key) end
        if cfg.itemDisabled and cfg.itemDisabled(key) then
            local tip = cfg.itemDisabledTooltip
            if type(tip) == "function" then tip = tip(key) end
            return tip and E.DisabledTooltip(tip, cfg.itemRequireState) or true
        end
    end
    result.setValue = function(key, ...)
        if not locked() or key == "solid" then return cfg.setValue(key, ...) end
    end
    return result
end

local function rowSpec(cfg, locked)
    if not cfg then return end
    local label = cfg.text
    if (thresholds[label] and thresholds[label] == cfg.type)
        or (cfg.type == "slider" and (label == "Border Width Offset" or label == "Border Height Offset")) then
        return disable(cfg, locked)
    end
    if label == "Border Texture" and cfg.type == "dropdown" and cfg.values and cfg.values.solid then
        return borderTexture(cfg, locked)
    end
    if label == "Fill Color" and cfg.type == "multiSwatch" and cfg.swatches then
        local result = copy(cfg)
        result.swatches = copy(cfg.swatches)
        for index, swatch in ipairs(cfg.swatches) do
            if swatch.tooltip == "Gradient" and swatch.gradientPicker then
                result.swatches[index] = disable(swatch, locked, cfg)
            end
        end
        return result
    end
    return cfg
end

local installed
function S.installBarLocks(isPage, locked)
    if installed then return true end
    local W = E and E.Widgets
    if not (W and W.DualRow and E.BuildInlineCog) then return false end
    installed = true

    local dualRow = W.DualRow
    W.DualRow = function(self, parent, y, left, right, ...)
        if self == W and isPage() then
            local border = left and left.text == "Border Texture" and left.getValue
            if border and right and right.text == "Border Size" then
                right = disable(right, function() return locked() and border() ~= "solid" end)
            end
            left, right = rowSpec(left, locked), rowSpec(right, locked)
        end
        return dualRow(self, parent, y, left, right, ...)
    end

    local inlineCog = E.BuildInlineCog
    E.BuildInlineCog = function(region, opts, ...)
        if isPage() and opts then
            local host = unsupportedCogs[opts.title]
            local unsupported = host and slot(region, host)
            if unsupported or (opts.show and slot(region, "Enable Stack Threshold")) then
                opts = disable(opts, locked)
            end
            if opts.rows and (unsupported or (opts.title == "Duration Text Settings" and slot(region, "Duration Text"))) then
                local original = opts.rows
                opts = copy(opts)
                opts.rows = copy(original)
                for index, row in ipairs(original) do
                    if unsupported or row.label == "Decimals" or row.label == "Decimal Threshold" then
                        opts.rows[index] = disable(row, locked)
                    end
                end
            end
        end
        return inlineCog(region, opts, ...)
    end

    local inlineSwatches = E.BuildInlineSwatches
    if inlineSwatches then
        E.BuildInlineSwatches = function(region, swatches, opts, ...)
            if slot(region, "Border Size") and isPage() then
                local result = copy(swatches)
                for index, swatch in ipairs(swatches) do
                    if swatch.tooltip == "Gradient" or swatch.tooltip == "Class Colored"
                        or swatch.tooltip == "Accent Colored" then
                        result[index] = disable(swatch, locked, opts)
                    end
                end
                swatches = result
            end
            return inlineSwatches(region, swatches, opts, ...)
        end
    end

    local colorSwatch, pool = E.BuildColorSwatch, E._Pool
    if colorSwatch and pool and pool.CreateFrame and E.RegisterWidgetRefresh then
        E.BuildColorSwatch = function(region, level, get, set, ...)
            if not (slot(region, "Enable Stack Threshold") and isPage()) then
                return colorSwatch(region, level, get, set, ...)
            end
            local swatch, refresh = colorSwatch(region, level, get, guard(set, locked), ...)
            -- The page builds this swatch and its native threshold blocker by
            -- hand, so it does not take a disabled spec like the other widgets.
            local block = pool.CreateFrame("Frame", nil, swatch)
            block:SetAllPoints()
            block:SetFrameLevel(swatch:GetFrameLevel() + 11)
            block:EnableMouse(true)
            block:SetScript("OnEnter", function() E.ShowWidgetTooltip(swatch, E.L(unavailable)) end)
            block:SetScript("OnLeave", E.HideWidgetTooltip)
            local function refreshBlock() block:SetShown(locked() and true or false) end
            E.RegisterWidgetRefresh(refreshBlock)
            refreshBlock()
            return swatch, refresh
        end
    end
    return true
end
