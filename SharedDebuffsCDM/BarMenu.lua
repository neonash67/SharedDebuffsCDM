if EUI_CLIENT_BLOCKED then return end
-- The options page owns the dropdown, including pooling and search.
-- Only the companion owns the saved choice.
local _, S = ...
if S.failed then return end
local E, ns = EllesmereUI, S.ns
local module, page = "EllesmereUICooldownManager", "Tracking Bars"
local installed, waiting, current
local warning = "Tracking Bars menu unavailable. Use /cdmdebuffs bars."
local function isPage()
    if S.failed or E._prebuilding then return false end
    if E._buildingModule or E._buildingPage then
        return E._buildingModule == module and E._buildingPage == page
    end
    return E:GetActiveModule() == module and E:GetActivePage() == page
end

local function visible()
    return isPage() and not E._panelCollapsed and E:IsShown()
end

-- A recycled row or an old popup can outlive the bar, profile or spec
-- selected at build time. Never let it retarget a different saved rule.
local function state(ctx, choice)
    if not ctx or current ~= ctx or S.failed then return end
    if ctx.row and (E._Pool.IsIdle(ctx.row) or E._Pool.Gen(ctx.row) ~= ctx.gen) then return end
    local cfg = ctx.getStore()
    if cfg ~= ctx.cfg or E.IsSecret(cfg.spellID) or cfg.spellID ~= ctx.spell then return end
    local index, unit, reason, profile, spec = S.barChoiceState(cfg, choice)
    if index == ctx.index and profile == ctx.profile and spec == ctx.spec then
        return unit or "default", reason
    end
end

local function locked()
    local ok, unit, reason = pcall(state, current)
    return ok and unit ~= nil and unit ~= "default" and not reason
end

local function blocked(ctx, choice)
    local why = S.barEditBlock()
    if why then return why end
    local unit, reason = state(ctx, choice)
    if not unit then return "Reopen Tracking Bars to select the current bar." end
    if reason and (unit == "default" or (choice and choice ~= "default")) then
        return "Shared Debuffs unavailable - " .. reason .. "."
    end
end

-- EUI pools its status dots with the page. Keep the dropdown and label
-- tooltip usable even when a build lacks this optional decoration.
local function addConflictDot(ctx, tooltip)
    local region = ctx.row._leftRegion
    local amber = E.STATUS_COLORS and E.STATUS_COLORS.amber
    if not (region and region._label and amber and E.MakeStatusDot and E.PanelPP and E.PanelPP.Point
        and E.ShowWidgetTooltip and E.HideWidgetTooltip) then return end
    local dot = E.MakeStatusDot(region, amber[1], amber[2], amber[3])
    E.PanelPP.Point(dot, "LEFT", region._label, "RIGHT", 8, 0)
    dot:SetMouseMotionEnabled(true)
    dot:SetMouseClickEnabled(false)
    dot:SetScript("OnEnter", function(self)
        if visible() and state(ctx) then E.ShowWidgetTooltip(self, tooltip) end
    end)
    dot:SetScript("OnLeave", E.HideWidgetTooltip)
end

local function makeRow(ctx, W, parent, y)
    local selected, reason = state(ctx)
    local guidance = (selected == "equivalent" and reason) or S.barGuidance(ctx.cfg, ctx.index)
    local tooltip = guidance and (guidance .. ".")
        or "Target tracks enemy debuffs. Player tracks buffs on you. Use the same source across a group."
    local values, order = S.barSourceLabels, {"default", "target", "player"}
    if selected == "equivalent" or (S.valid(ctx.spell) and S.equivalent(ctx.spell)) then
        local hint = S.equivalentHint(ctx.spell)
        if hint and not guidance then tooltip = tooltip .. " " .. hint end
        values = {}
        for key, label in pairs(S.barSourceLabels) do values[key] = label end
        values.equivalent = S.equivalentLabel
        order = {"default", "target", "equivalent", "player"}
    end
    local row, height = W:DualRow(parent, y, {
        type="dropdown", text="Track Aura From", dropdownWidth=ctx.width,
        values=values, order=order, noCapture=true, rawTooltip=true,
        tooltip=tooltip,
        disabled=function() return blocked(ctx) ~= nil end,
        disabledTooltip=function() return blocked(ctx) end,
        disabledValues=function(choice) return blocked(ctx, choice) end,
        getValue=function() return state(ctx) or "default" end,
        setValue=function(choice)
            if not ctx.row or not visible() or not ctx.row:IsVisible() or blocked(ctx, choice) then return end
            -- A forced page rebuild can replace this row. Compare the actual
            -- choices at click time instead of relying on its initial label.
            local conflict = choice ~= "default" and S.barGuidance(ctx.cfg, ctx.index)
            if S.setBarChoice(ctx.cfg, choice) and choice ~= "default" then
                local reason = S.barGuidance(ctx.cfg, ctx.index)
                if reason then
                    S.say(reason .. ".")
                elseif conflict and S.barSource(ctx.cfg, ctx.index) then
                    S.say("Group source and visibility now match. Close options and use /cdmdebuffs bars to check sharing.")
                end
            end
        end,
    }, E.BlankRowCfg())
    row._noUndo = true
    ctx.row, ctx.gen = row, E._Pool.Gen(row)
    if guidance then pcall(addConflictDot, ctx, tooltip) end
    return height
end

local function prepare(opts)
    local cfg = opts.getStore()
    local index, _, _, profile, spec = S.barChoiceState(cfg)
    if not index or E.IsSecret(cfg.spellID) then return end
    -- Match the adjacent EUI visibility checklist, including its default width.
    return {cfg=cfg, spell=cfg.spellID, getStore=opts.getStore, index=index, profile=profile, spec=spec,
        width=opts.width or 210}
end

local function extend(original, W, parent, y, opts, right, ...)
    -- This combination identifies the individual bar page. Group settings,
    -- other modules, the search prebuild and ordinary visibility rows pass through.
    local extra = type(opts) == "table" and opts.extraItems
    if not (type(extra) == "table" and type(extra[1]) == "table" and extra[1].key == "hideWhenInactive"
        and opts.legacyKey == "barVisibility" and type(opts.getStore) == "function"
        and type(right) == "table" and right.text == "Show Icon" and W == E.Widgets and isPage()) then
        return original(W, parent, y, opts, right, ...)
    end
    current = nil
    local ok, ctx = pcall(prepare, opts)
    if not ok then S.recordError("Tracking Bar options", ctx) end
    if not ok or not ctx then return original(W, parent, y, opts, right, ...) end
    current = ctx
    local options = {}
    for k,v in pairs(opts) do options[k] = v end
    if not opts.disabledFn then
        options.disabledFn = function() return current == ctx and locked() end
        options.disabledTooltip = "To change Visibility, set Track Aura From to CDM Default."
        options.rawTooltip = true
    end
    local row, height = original(W, parent, y, options, right, ...)
    if type(height) ~= "number" or type(y) ~= "number" then
        current, S.barMenuWarning = nil, warning
        return row, height
    end
    local built, extraHeight = pcall(makeRow, ctx, W, parent, y - height)
    if not built then S.recordError("Tracking Bar menu", extraHeight) end
    if not built or type(extraHeight) ~= "number" then
        current, S.barMenuWarning = nil, warning
        return row, height
    end
    S.barMenuWarning = nil
    -- The duration cog is built earlier in the same pass. Refresh its
    -- disabled state once the page has supplied the selection getter.
    if locked() and C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            if current == ctx and visible() and locked() then E:RefreshPage() end
        end)
    end
    return row, height + extraHeight
end

function S.refreshBarMenu()
    -- EUI defers a forced refresh until the folded panel reopens.
    if installed and isPage() and E:IsShown() then E:RefreshPage(true) end
end

local function audioLocked(cfg)
    local _, unit, reason = S.barChoiceState(cfg)
    return unit and not reason
end

function S.installBarMenu()
    if installed or S.failed or not S.ready then return end
    -- ADDON_LOADED can fire inside EnsureLoaded, before its deferred
    -- widget factories run. Install after the drain, before the first page.
    if not E._deferredLoaded and type(E.EnsureLoaded) == "function" then
        if not waiting then
            waiting = true
            hooksecurefunc(E, "EnsureLoaded", function()
                if not installed and E._deferredLoaded then S.installBarMenu() end
            end)
        end
        return
    end
    local original = E.BuildVisibilityRow
    if not (type(original) == "function" and E.Widgets and E.Widgets.DualRow and E.RefreshPage
        and E.GetActiveModule and E.GetActivePage and E.IsShown and E._Pool and E._Pool.Gen and E._Pool.IsIdle
        and E.BuildInlineCog and S.installBarLocks) then
        if C_AddOns.IsAddOnLoaded("EllesmereUIOptions") then S.barMenuWarning = warning end
        return
    end
    installed = true
    S.barMenuWarning = nil
    E.BuildVisibilityRow = function(...) return extend(original, ...) end
    -- The native picker uses this predicate for both its speaker button
    -- and right-click menu. Leave runtime audio and other pages untouched.
    local canCue = ns.TBB_BarCanCue
    if type(canCue) == "function" then
        ns.TBB_BarCanCue = function(cfg, ...)
            if cfg and isPage() then
                local ok, shared = pcall(audioLocked, cfg)
                if ok and shared then return false end
            end
            return canCue(cfg, ...)
        end
    end
    S.installBarLocks(isPage, locked)
end
