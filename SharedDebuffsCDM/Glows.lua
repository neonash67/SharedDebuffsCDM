if EUI_CLIENT_BLOCKED then return end
-- CDM attaches its glows to the original viewer icon. A replacement icon
-- gets its own display-only slot with exactly the same aura filter. The
-- engine controls presence and stacks. Lua controls only public settings.
local _, S = ...
if S.failed then return end
local E, ns, AK = EllesmereUI, S.ns, S.AK
local live, watching, installed = {}, false, false
local tracked = {}
local assignments
local serial = 0
local events = CreateFrame("Frame")
local drawError = "EUI CDM could not draw an effect. Check its settings and reload."

local function warn(why)
    S.glowWarning = "Glow skipped. " .. why
end

local update
local function syncSlot(g)
    if not g.container or not g.suspended then return end
    if InCombatLockdown() then
        -- The same layer may be reassigned before combat ends. Read its
        -- current owner state when the queue drains.
        g.afterCombat = g.afterCombat or function() syncSlot(g) end
        S.afterCombat.Defer(g, g.afterCombat)
        return
    end
    g.recast = nil
    local enable = live[g] == true
    local slot = g.container
    if type(slot.SetAuraSlotEnabled) ~= "function" then
        return warn("Aura slot control unavailable.")
    end
    -- Forever refreshes after changing the flag. A failed refresh leaves
    -- the flag uncertain, so never show this layer until a resume succeeds.
    local ok, err = pcall(slot.SetAuraSlotEnabled, slot, "glow", enable)
    if not ok then
        S.recordError("Glow tracking", err)
        return warn(drawError)
    end
    if enable and live[g] then
        g.suspended = nil
        update(g)
    end
end

local function park(g, personal)
    if not personal then g.recast = nil end
    if not live[g] and (not g.failed or g.suspended) then return end
    -- In combat the queued disable has not touched the slot yet. Remember
    -- only a healthy personal layer, never a settings or failure suspension.
    if personal and g.container and not g.suspended and not g.failed and InCombatLockdown() then
        g.recast = g.entry or true
    end
    live[g] = nil
    if not next(live) then events:UnregisterAllEvents() end
    g.entry, g.show = nil, nil
    g.proxy:Hide()
    if g.container then
        g.suspended = true
        syncSlot(g)
    end
end

function S.parkGlows(owner, personal)
    tracked[owner] = nil
    if owner.glows then
        for _, g in ipairs(owner.glows) do park(g, personal) end
    end
end

local function fault(g, err)
    S.recordError("Glow display", err)
    if g then
        g.failed = true
        park(g)
    end
    warn(drawError)
end

-- Don't treat the personal viewer cache as evidence about a different
-- any-caster rule. This includes the interval before a new row is built.
local function shared(id)
    for _, r in pairs(S.entries) do
        if (r.ids and r.ids[id]) or S.sameRankFamily(id, r.sid) then return true end
    end
end

-- Match the CDM assignment, never a button position or an action-bar spell.
function S.glowOwner(key)
    if not watching or not next(tracked) then return end
    if type(key) == "string" then
        local cd = tonumber(key:match("^cdm_(%d+)$"))
        if cd then
            for o, ctx in pairs(tracked) do if ctx.cd == cd then return o end end
        end
    elseif type(key) == "table" and assignments then
        for o, ctx in pairs(tracked) do
            local entries = assignments[ctx.key]
            if entries then
                for _, e in ipairs(entries) do if e == key then return o end end
            end
        end
    end
end

function S.glowLimit(o, sid, mode)
    if mode == "USABLE" then
        return "Shared Debuffs tracks auras. Glow When Usable needs the original EUI CDM button."
    end
    if not S.valid(sid) then return end
    if o.ids[sid] then
        if mode == "MISSING" then return "Shared Debuffs can glow this aura only while it is active." end
    elseif shared(sid) then
        return "Shared Debuffs can use this shared aura only on its own icon."
    end
end

-- CDM accepts numeric strings on the secondary condition. Keep an
-- unreadable ID (false) distinct from a condition not yet chosen (nil).
local function secondaryID(e)
    if e.andMode ~= "and" or type(e.conditions) ~= "table" then return end
    local rule = e.conditions[1]
    if type(rule) ~= "table" then return end
    if E.IsSecret(rule.spellID) then return false end
    return tonumber(rule.spellID)
end

local function spellOf(g) return g.sid end
local function passes(g)
    if g.failed or not g.ready or (g.owner.unit == "target" and not g.hostile and not g.idle) then return false end
    local e = g.entry
    if (ns._cdmGlowOOCGate or (e and e.onlyInCombat)) and not InCombatLockdown()
        and not (UnitAffectingCombat and UnitAffectingCombat("player")) then return false end
    if not e then return true end

    -- When the rule names this icon, the slot itself supplies Active.
    -- Additional ordinary CDM triggers use CDM's existing boolean cache.
    local cache = ns._tickBlizzActiveCache
    if not g.same then
        if not cache then return false end
        local active = cache[e.spellID]
        if E.IsSecret(active) then return false end
        if e.mode == "MISSING" then
            if active then return false end
        elseif not active then return false end
    end
    if e.andMode or e.healthAbove or e.healthBelow or e.heroTree then
        if not ns.BarGlowCombine then return false end
        -- Missing means absent from a readable cache. A temporarily
        -- unavailable cache must not satisfy the secondary condition.
        if e.andMode then
            local sid = secondaryID(e)
            if sid == false or (sid and sid > 0 and (not cache or E.IsSecret(cache[sid]))) then return false end
        end
        if e.healthAbove or e.healthBelow then
            if E.IsSecret(UnitHealth("player")) or E.IsSecret(UnitHealthMax("player")) then return false end
        end
        if not ns.BarGlowCombine(e, true, cache) then return false end
    end
    if e.swingWindow and not (ns.BarGlowSwingPass and ns.BarGlowSwingPass(e, g, spellOf)) then
        return false
    end
    return true
end

update = function(g)
    if g.suspended then return end
    local ok, on = pcall(passes, g)
    if not ok then return fault(g, on) end
    if g.show ~= on then
        g.show = on
        g.proxy:SetAlpha(on and 1 or 0)
    end
end

local function conditions()
    for g in pairs(live) do update(g) end
end

local function overlayConditions()
    for g in pairs(live) do
        local e = g.entry
        if e and (not g.same or e.andMode or e.healthAbove or e.healthBelow or e.swingWindow) then
            update(g)
        end
    end
end

function S.refreshGlows(force, hostile)
    for g in pairs(live) do
        if g.owner.unit == "target" and (force or g.hostile ~= hostile) then
            g.hostile = hostile
            local ok, err = true
            if g.container and hostile and not g.suspended then
                ok, err = pcall(g.container.UpdateAllAuras, g.container)
            end
            if ok then update(g) else fault(g, err) end
        end
    end
end

-- Read the active profile once per pass, including the first placement
-- after a spec change. Never retain a previous profile on an API error.
function S.readGlows()
    assignments, S.glowWarning = nil, nil
    if not ns.GetBarGlows then return end
    local ok, bg = pcall(ns.GetBarGlows)
    if ok and bg and bg.enabled then assignments = bg.assignments end
end

-- Only the public CDM settings callbacks need a rebuild. Combat edges and
-- CDM's condition updates never rebuild a slot or touch its aura button.
local function changed()
    if not watching then return end
    S.readGlows()
    -- CDM also calls RequestBarGlowUpdate at the end of every reanchor.
    -- Refresh only the existing effects. Never schedule another layout here.
    for o, ctx in pairs(tracked) do
        if o.glows or (assignments and assignments[ctx.key]) then
            S.syncGlows(o, ctx.parent, ctx.anchor, ctx.cd, ctx.bd, ctx.ss, ctx.w, ctx.h)
        end
    end
end
events:SetScript("OnEvent", conditions)
function S.trackGlows(on)
    watching = on
    if not on then
        events:UnregisterAllEvents()
        wipe(tracked)
        for g in pairs(live) do park(g) end
        assignments, S.glowWarning = nil, nil
        return
    end
    if not installed then
        for _, key in ipairs({"RequestBarGlowUpdate", "RequestUpdate"}) do
            if type(ns[key]) == "function" then hooksecurefunc(ns, key, changed) end
        end
        if type(ns.UpdateOverlayVisuals) == "function" then hooksecurefunc(ns, "UpdateOverlayVisuals", overlayConditions) end
        if type(ns.RefreshGlowCombatGate) == "function" then hooksecurefunc(ns, "RefreshGlowCombatGate", conditions) end
        installed = true
    end
end

local function draw(g, host, mask)
    host:SetSize(g.w, g.h)
    local G = E.Glows
    G.StartSpecGlow(host, g.spec, g.w, g.h, "engine", mask and {maskWith=mask})
    -- CDM's count mask must cover backgrounds and procedural textures too.
    if mask then
        for _, tex in ipairs({host:GetRegions()}) do
            if tex:GetObjectType() == "Texture" and tex._euiTGMask ~= mask then
                tex:AddMaskTexture(mask)
                tex._euiTGMask = mask
            end
        end
    end
    g.ready = true
end

-- Called by AuraKit at creation and on appearance changes. Never inspect a
-- button, its geometry, the formatted count or the visibility of its regions.
local function paint(button, d, style)
    local g = style.layer
    if g.failed then return end
    if not AK.CanTouchButton(button) then return AK.DeferRestyle(d.styleKey) end
    if not d.sharedHost then
        button:SetAllPoints(g.proxy)
        if button.SetMouseClickEnabled then button:SetMouseClickEnabled(false) end
        if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(false) end
        local host = CreateFrame("Frame", nil, button)
        host:EnableMouse(false)
        host:SetPoint("CENTER", button, "CENTER")
        d.sharedHost = host
        if g.fmt then
            local frame = CreateFrame("Frame", nil, host)
            frame:SetAllPoints(host)
            d.gate, d.mask = ns.CdmBuildGate(frame, host, 12)
            assert(d.gate and d.mask)
            button:SetApplicationCount(d.gate, {formatter=g.fmt})
        end
    end
    if d.gate then
        ns.CdmPlaceGate(d.gate, d.mask, d.sharedHost, math.max(12, math.ceil(math.max(g.w,g.h)*0.4)))
    end
    draw(g, d.sharedHost, d.mask)
    if live[g] then update(g) end
end
local function apply(button, d, style)
    local ok, err = pcall(paint, button, d, style)
    if not ok then fault(style.layer, err) end
end

local function newLayer(owner, parent, anchor)
    local proxy = CreateFrame("Frame", nil, parent, "DisableUntrustedLayoutScriptsTemplate")
    proxy:SetPoint("TOPLEFT", anchor, "TOPLEFT")
    proxy:EnableMouse(false)
    proxy:SetAlpha(0)
    serial = serial + 1
    local key = "SharedDebuffsCDM:glow:" .. serial
    local g = {owner=owner, proxy=proxy, key=key, spec={}}
    AK.styles[key] = {width=1, height=1, noRegions=true, noTooltips=true, applyExtra=apply, layer=g}
    return g
end

-- Bar Glows assignments have no inherited line or background settings.
local noBarSettings = {}
local function configure(g, style, mode, r, green, b, bd, w, h, fmt, idle)
    -- A general visibility glow follows the displayed effect. Stack gates
    -- and explicit Bar Glow triggers stay on the configured spell.
    local o = g.owner
    local display = not g.entry and not fmt
    local ids = display and o.candidates or o.ids
    local sig = display and o.candidateSig or o.sig
    bd = bd or noBarSettings
    local spec = g.spec
    if mode == "class" then
        local cc = E.GetClassColor(E._playerClass)
        r, green, b = cc.r, cc.g, cc.b
    elseif mode ~= "custom" then r, green, b = nil, nil, nil end
    local view = ns.GLOW_VIEW
    local index = view and view.toShared[style] or style
    local appearance = spec.style ~= index or spec.r ~= r or spec.g ~= green or spec.b ~= b
        or spec.lines ~= bd.buffGlowLines or spec.thickness ~= bd.buffGlowThickness
        or spec.speed ~= bd.buffGlowSpeed or spec.bg ~= bd.buffGlowBackground
        or spec.bgR ~= bd.buffGlowBackgroundR or spec.bgG ~= bd.buffGlowBackgroundG
        or spec.bgB ~= bd.buffGlowBackgroundB
    local dirty = appearance or g.w ~= w or g.h ~= h
    if g.recast then
        if not dirty and g.recast == (g.entry or true) and g.sig == sig
            and g.fmt == fmt and g.idle == idle then
            g.suspended = nil
        end
        g.recast = nil
    end
    spec.style, spec.r, spec.g, spec.b = index, r, green, b
    spec.lines, spec.thickness, spec.speed = bd.buffGlowLines, bd.buffGlowThickness, bd.buffGlowSpeed
    spec.bg = bd.buffGlowBackground
    spec.bgR, spec.bgG, spec.bgB = bd.buffGlowBackgroundR, bd.buffGlowBackgroundG, bd.buffGlowBackgroundB
    if g.w ~= w or g.h ~= h then
        g.w, g.h = w, h
        g.proxy:SetSize(w,h)
    end
    if g.idle ~= idle or g.fmt ~= fmt then
        if g.container then AK.ReleaseContainer(g.container); g.container = nil end
        if g.plain then g.plain:Hide() end
        g.idle, g.fmt, g.ready, g.suspended = idle, fmt, false, nil
    end
    if idle then
        -- Glow When Visible on a retained icon includes the inactive art.
        if not g.plain then
            g.plain = CreateFrame("Frame", nil, g.proxy)
            g.plain:SetPoint("CENTER", g.proxy, "CENTER")
            g.plain:EnableMouse(false)
        end
        g.plain:Show()
        if dirty or not g.ready then draw(g, g.plain) end
    elseif not g.container then
        g.container = assert(AK.CreateContainer(g.proxy, o.unit, {
            point={"CENTER", g.proxy, "CENTER"},
            slots={{key="glow", filter=o.filter, style=g.key, candidateFilters={includeSpellIDs=ids}}},
        }))
        g.sig = sig
    else
        if g.sig ~= sig then
            g.sig = nil
            g.container:SetAuraSlotCandidateFilters("glow", {includeSpellIDs=ids})
            g.sig = sig
        end
        -- A pooled layer can now represent a different rule. Its previous
        -- color/style would be misleading until AuraKit can repaint it.
        if appearance then g.ready = false end
        if dirty then AK.RestyleSoon(g.key) end
    end
end

local function sync(o, parent, anchor, entries, bd, ss, w, h)
    local n = 0
    local function add(entry, style, threshold, op, idle)
        local fmt
        if threshold then
            local lo, hi = ns.CdmGateRange(op or "gte", tonumber(threshold) or 2)
            fmt = ns.CdmGateFormatter(lo, hi)
            if not fmt then return warn("Stack formatting is unavailable.") end
        end
        local mode, r, green, b
        if entry then
            mode = entry.colorMode
            local c = entry.glowColor
            if c then r, green, b = c.r, c.g, c.b end
        else
            mode = (ss and ss.buffGlowColor) or bd.buffGlowMode
            if ss and ss.buffGlowColor == "custom" then
                r, green, b = ss.buffGlowColorR, ss.buffGlowColorG, ss.buffGlowColorB
            else
                r, green, b = bd.buffGlowR, bd.buffGlowG, bd.buffGlowB
            end
        end
        n = n + 1
        o.glows = o.glows or {}
        local g = o.glows[n] or newLayer(o, parent, anchor)
        o.glows[n] = g
        if g.failed then return warn(drawError) end
        if g.sid ~= o.sid then g.recast = nil end
        g.entry, g.same, g.sid = entry, entry and o.ids[entry.spellID], o.sid
        g.hostile = o.unit ~= "target" or S.enemy()
        local level = parent:GetFrameLevel()+12
        if level ~= g.level then g.proxy:SetFrameLevel(level); g.level = level end
        local ok, err = pcall(configure, g, style, mode, r, green, b, not entry and bd, w, h, fmt, idle or false)
        if not ok then return fault(g, err) end
        -- The first paint can fail synchronously inside CreateContainer.
        if g.failed then return park(g) end
        local fresh = not live[g]
        if not next(live) then
            events:RegisterEvent("PLAYER_REGEN_DISABLED")
            events:RegisterEvent("PLAYER_REGEN_ENABLED")
        end
        live[g] = true
        if g.suspended then
            g.proxy:SetAlpha(0)
            syncSlot(g)
        else
            update(g)
        end
        if fresh and not g.failed then g.proxy:Show() end
    end
    local style = tonumber((ss and ss.buffGlow) or bd.buffGlowType) or 0
    local threshold = ss and ss.buffGlowStackEnabled and (ss.buffGlowStackThreshold or 2)
    local visible = ss and ss.glowWhenVisible
    if style > 0 or visible or threshold then
        add(nil, style > 0 and style or 6, threshold, ss and ss.buffGlowStackOperator, visible and o.fixed and not threshold)
    end
    if entries then
        for _, e in ipairs(entries) do
            local sid = e.spellID
            local andID = secondaryID(e)
            local limit = S.glowLimit(o, sid, e.mode)
            if limit then
                warn(limit)
            elseif S.valid(sid) and (not e.mode or e.mode == "ACTIVE" or e.mode == "MISSING") then
                if (not o.ids[sid] and e.mode ~= "MISSING" and e.stackEnabled)
                    or (andID and S.valid(andID) and shared(andID)) then
                    warn("A separate shared trigger or a stack rule on another icon needs native EUI CDM.")
                else
                    add(e, e.glowStyle or 1, e.mode ~= "MISSING" and e.stackEnabled and (e.stackThreshold or 2), e.stackOperator)
                end
            end
        end
    end
    if o.glows then
        for i = n+1, #o.glows do park(o.glows[i]) end
    end
end

function S.syncGlows(owner, parent, anchor, cd, bd, ss, w, h)
    if not (E.Glows and E.Glows.StartSpecGlow) then return end
    local entries
    if cd then
        local ctx = tracked[owner] or {}
        tracked[owner] = ctx
        if ctx.cd ~= cd then ctx.key = "cdm_" .. cd end
        ctx.parent, ctx.anchor, ctx.cd, ctx.bd, ctx.ss, ctx.w, ctx.h = parent, anchor, cd, bd, ss, w, h
        entries = assignments and assignments[ctx.key]
    end
    if not entries and not owner.glows and (tonumber(bd.buffGlowType) or 0) <= 0
        and not (ss and (ss.buffGlow or ss.buffGlowStackEnabled or ss.glowWhenVisible)) then return end
    local ok, err = pcall(sync, owner, parent, anchor, entries, bd, ss, w, h)
    if not ok then
        S.recordError("Glow settings", err)
        S.parkGlows(owner)
        warn("Unsupported glow settings.")
    end
end
