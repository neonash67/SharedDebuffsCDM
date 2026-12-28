if EUI_CLIENT_BLOCKED then return end
-- The options page owns the dropdown, including pooling and search.
-- Only the companion owns the saved choice.
local _, S = ...
if S.failed then return end
local E, ns = EllesmereUI, S.ns
local module, page = "EllesmereUICooldownManager", "Tracking Bars"
local installed, waiting, current
local warning = "Tracking Bars menu unavailable. Use /sdb bars."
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
    return S.barChoiceBlock(unit, choice, reason)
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

local hints = {
    default="Let EUI CDM control this bar.",
    target="Track this debuff on your enemy target, whoever applied it.",
    others="Track other casters' debuffs on your enemy target. Excludes you and your pet.",
    player="Track this buff on you, whoever applied it.",
}

local function sourceOptions(ctx, selected)
    -- Only narrow the list for known aura families. A cast's harmful flag alone
    -- cannot distinguish the aura on the caster from one on the target.
    local ranks = S.rankOf[ctx.spell]
    local pair = S.pairMember(ctx.spell)
    local enemy = pair or (ranks and ranks.enemy)
    local buff = ranks and ranks.raidBuff
    -- Group guidance names both units explicitly when resolving mixed sources.
    local grouped = ns.TBBBarGroupID(ctx.cfg) ~= 0
    local showTarget = grouped or enemy or not buff or (selected and selected ~= "default" and selected ~= "player")
    local showPlayer = grouped or buff or not enemy or selected == "player"
    local values, order = {}, {}
    local function add(key, label)
        values[key] = label or S.barSourceLabels[key]
        order[#order + 1] = key
    end
    add("default")
    if showTarget then
        add("target", not showPlayer and "Any Caster")
        add("others")
    end
    if pair or selected == "equivalent" then add("equivalent", S.groupLabel(ctx.spell)) end
    if showPlayer then add("player", not showTarget and "Any Caster") end

    local function hint(key)
        if key ~= "equivalent" then return hints[key] end
        return S.equivalentHint(ctx.spell, true) or "Track either supported debuff on your enemy target."
    end
    -- EUI builds the item decorations when it creates the popup. A change
    -- rebuilds the page, so the selection belongs to this row only.
    local function accent(key)
        if key == selected and E.GetAccentColor then return E.GetAccentColor() end
    end
    local owner
    values._menuOpts = {
        labelColor=accent, iconColor=accent, iconInset=10,
        iconSize=function() return 6 end,
        icon=function(key)
            if key == selected then return "Interface\\Buttons\\WHITE8X8" end
        end,
        onItemHover=function(key, item)
            if E.ShowWidgetTooltip and E.HideWidgetTooltip and visible() and state(ctx) and values[key] then
                owner = item
                E.ShowWidgetTooltip(item, hint(key))
            end
        end,
        onItemLeave=function(_, item)
            if owner and owner == item then
                owner = nil
                E.HideWidgetTooltip()
            end
        end,
    }
    local summary = selected == "default" and "Choose which casts to track on this bar." or hint(selected)
    return values, order, summary, hint
end

-- Use the same pooled checklist as the adjacent Visibility control. The
-- original dropdown remains the fallback on clients without this widget.
function S.barUsesChecklist()
    if not (E.BuildVisOptsCBDropdown and E.PanelPP and E.PanelPP.Point and E.RegisterWidgetRefresh) then return false end
    if not current or not current.row then return true end
    local region = current.row._leftRegion
    return region and region._control ~= nil
end

local function attachChecklist(ctx, cfg, hint)
    local region = ctx.row._leftRegion
    if not S.barUsesChecklist() then return end
    local items = {}
    local function checked(key)
        local choice = cfg.getValue()
        return choice == key or (choice == "equivalent" and key == "target")
    end
    local function nextValue(key, on)
        if on then return key end
        if key == "equivalent" and not blocked(ctx, "target") then return "target" end
        return "default"
    end
    -- Expanding a spell includes all casters. Never silently remove the
    -- player's exclusion, even when the widget calls the setter directly.
    local function expansionLock(key)
        if key == "equivalent" and checked("others") then
            return "Choose " .. cfg.values.target .. " first. This option includes casts from you and your pet."
        end
    end
    for _, key in ipairs(cfg.order) do
        if key ~= "default" then
            local label = cfg.values[key]
            if key == "equivalent" then
                label = S.barExpansionLabel(ctx.spell)
            end
            local function why() return blocked(ctx, nextValue(key, not checked(key))) or expansionLock(key) end
            items[#items + 1] = {
                key=key, label=label, isModifier=true, lockedFn=why, lockedTooltip=why,
                tooltip=key == "equivalent" and ("Beta. " .. hint(key) .. " Includes any caster.")
                    or (hint(key) .. " Clear all checkboxes to restore EUI CDM Default."),
            }
        end
    end
    -- Only dress this checklist while open. EUI owns the popup and may
    -- recycle its rows. Leave the native boxes intact on older widget builds.
    local marks, pending = {}, false
    local function paint()
        for i, mark in ipairs(marks) do
            local item, label = items[i], mark.row._lbl
            mark.draw(checked(item.key))
            -- EUI restores the resting RGB after a click but leaves the
            -- locked alpha in place until hover. Keep its colour and reset
            -- only the opacity of an enabled label.
            if label.GetTextColor then
                local r, g, b, alpha = label:GetTextColor()
                if alpha ~= 1 and not item.lockedFn() then label:SetTextColor(r, g, b, 1) end
            end
        end
    end
    local function opened(button)
        local menu = button._ddMenu
        local rows = menu and menu._rows
        if not (rows and menu:IsShown() and #rows == #items and state(ctx) and S.makeSourceMark) then return end
        for i, entry in ipairs(rows) do
            local row = entry.frame
            if not (row and row._box and row._lbl and row.CreateLine and entry.label == items[i].label) then return end
        end
        for i, entry in ipairs(rows) do
            local row = entry.frame
            if not marks[i] or marks[i].row ~= row then
                marks[i] = {row=row, draw=S.makeSourceMark(row)}
            end
            row._box:Hide()
            row._lbl:SetPoint("LEFT", row, "LEFT", 10, 0)
            row._lbl:SetPoint("RIGHT", row, "RIGHT", -30, 0)
        end
        paint()
    end
    local function closed()
        for _, mark in ipairs(marks) do
            local row = mark.row
            mark.draw(false, true)
            row._box:Show()
            row._lbl:SetPoint("LEFT", row._box, "RIGHT", 8, 0)
            row._lbl:SetPoint("RIGHT", row, "RIGHT", -10, 0)
        end
        if not pending then return end
        pending = false
        if state(ctx) then S.refreshBarMenu() end
    end
    local function set(key, on)
        if type(cfg.values[key]) ~= "string" or key == "default" or checked(key) == on or expansionLock(key) then return end
        -- Save and update tracking now. RefreshPage(true) destroys an open
        -- checklist, so coalesce only the options rebuild until dismissal.
        if cfg.setValue(nextValue(key, on), true) then
            pending = true
            paint()
        end
    end
    local button, refresh = E.BuildVisOptsCBDropdown(region, cfg.dropdownWidth, region:GetFrameLevel() + 2,
        items, checked, set, nil, 8, nil, nil, closed, {
            disabled=cfg.disabled, disabledTooltip=cfg.disabledTooltip, rawTooltip=true,
            summaryFn=function() return cfg.values[cfg.getValue()] or cfg.values.default end,
        })
    button:HookScript("OnClick", opened)
    E.PanelPP.Point(button, "RIGHT", region, "RIGHT", -20, 0)
    E.RegisterWidgetRefresh(refresh)
    region._control:Hide()
    region._control, region._lastInline = button, nil
end

local function makeRow(ctx, W, parent, y)
    local selected, reason = state(ctx)
    local guidance = (selected == "equivalent" and reason) or S.barGuidance(ctx.cfg, ctx.index)
    local values, order, summary, hint = sourceOptions(ctx, selected)
    local tooltip = guidance and (guidance .. ".") or summary
    local width = ctx.width
    if values.equivalent then
        width = math.max(width, values.equivalent == S.equivalentLabel and 232 or 252)
    end
    local control = {
        type="dropdown", text="Shared Debuffs", dropdownWidth=width,
        values=values, order=order, noCapture=true, rawTooltip=true,
        tooltip=tooltip,
        disabled=function() return blocked(ctx) ~= nil end,
        disabledTooltip=function() return blocked(ctx) end,
        disabledValues=function(choice) return blocked(ctx, choice) end,
        getValue=function() return state(ctx) or "default" end,
        setValue=function(choice, deferMenu)
            if type(values[choice]) ~= "string" or not ctx.row or not visible() or not ctx.row:IsVisible() or blocked(ctx, choice) then return end
            -- A forced page rebuild can replace this row. Compare the actual
            -- choices at click time instead of relying on its initial label.
            local conflict = choice ~= "default" and S.barGuidance(ctx.cfg, ctx.index)
            if not S.setBarChoice(ctx.cfg, choice, deferMenu == true) then return end
            if choice ~= "default" then
                local reason = S.barGuidance(ctx.cfg, ctx.index)
                if reason then
                    S.say(reason .. ".", "warning")
                elseif conflict and S.barSource(ctx.cfg, ctx.index) then
                    S.say("Group source and visibility now match. Close options and use /sdb bars to check sharing.")
                end
            end
            return true
        end,
    }
    local row, height = W:DualRow(parent, y, control, E.BlankRowCfg())
    row._noUndo = true
    ctx.row, ctx.gen = row, E._Pool.Gen(row)
    attachChecklist(ctx, control, hint)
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
        options.disabledTooltip = S.barResetHint() .. " Then change Visibility."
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
