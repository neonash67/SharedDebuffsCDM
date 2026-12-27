if EUI_CLIENT_BLOCKED then return end
-- Describe one row from CDM's viewer entries and saved choices.
local _, S = ...
if S.failed then return end
local E, ns, AK, AC = EllesmereUI, S.ns, S.AK, S.AC
local valid, secret = S.valid, E.IsSecret
local placementInfo = {}

-- CDM owns the linked timer. Its live viewer entry, not the companion
-- helpful aura, supplies both the countdown and stack text. A plain
-- AuraKit cell can occupy one slot in the same flow as all its neighbours.
local function timerLeft(source, now)
    local data = source.auraDataCached
    if secret(data) or type(data) ~= "table" then return end
    local left = ns.CDM_LinkedAuraLeft(source, now)
    if not secret(left) and type(left) == "number" and left > 0 then
        return left, data
    end
end

local function canCentreTimer(source, bd)
    if not AK.CreateStyledCell or not ns.CDM_LinkedAuraLeft or E._unlockActive
        or (bd.minSizeIcons or 0) > 0 or (bd.growDirection or "CENTER") ~= "CENTER" then
        return false
    end
    local ok, left = pcall(timerLeft, source, GetTime())
    return ok and left ~= nil
end

local function publicSpell(icon, cd, info)
    if valid(icon._phSpellID) then return icon._phSpellID end
    local clean = ns._cdmCleanSidByCDID and ns._cdmCleanSidByCDID[cd]
    if valid(clean) then return clean end
    local fc = ns._ecmeFC[icon]
    if fc and valid(fc.spellID) then return fc.spellID end
    if info and valid(info.spellID) then return info.spellID end
end

-- Plans are consumed one bar at a time. Reuse the tables, dropping frame,
-- profile and viewer references even when a bar falls back to fixed slots.
local plan, items = {}, {}
local function planItem(index, token, sid, pos, ss)
    local n = #plan + 1
    local item = items[n] or {}
    items[n] = item
    item.token, item.sid, item.display, item.pos, item.ss = token, sid, sid, pos, ss
    table.insert(plan, index, item)
    return item
end
local function clearPlan()
    for i = #plan, 1, -1 do
        wipe(plan[i])
        plan[i] = nil
    end
end

-- Keep just the last identifiable spell, even after the row recovers.
-- The IDs below are validated public IDs. Resolve the name only on request.
local function blockedBySpell(key, id, why)
    local last = S.lastLayoutBlocker or {}
    last.bar, last.id, last.reason = S.barName(key), id, why
    S.lastLayoutBlocker = last
    return nil, why
end

-- CDM asks for visibility before it reports the completed layout. Check the
-- base spell here too, since the displayed aura can have a different ID.
-- Reuse that lookup only for this placement.
function S.keepNativeTimer(cd, display, frame, bd)
    -- A failed early lookup must not disable the bar's settings resolver.
    -- Leave error handling to describe(), where fixed slots are available.
    local ok, info = pcall(S.info, cd)
    if not ok then info = nil end
    placementInfo[cd] = info
    return S.needsNativeTimer(info, display) and not canCentreTimer(frame, bd)
end

-- Leave only the span between the outermost timers in CDM's layout.
-- Moving neighbouring personal icons back to CDM would cost another pass.
local function nativeRun(key, bd, timer, custom)
    if E._unlockActive or (bd.minSizeIcons or 0) > 0 then
        return blockedBySpell(key, timer, "native self-debuff timer")
    end
    local first, last
    for i, item in ipairs(plan) do
        if item.timer then first, last = first or i, i end
    end
    local pending = false
    for i, item in ipairs(plan) do
        local keep = i >= first and i <= last
        if keep and not item.personal then return blockedBySpell(key, timer, "separated native timers") end
        if item.cd and not item.ph and item.hidden == keep then pending = true end
    end
    return true, nil, pending, custom, first, last
end

-- When a second timer starts or ends, a personal icon between the two
-- can still be on the previous side of the handoff. Draw around the
-- native slots CDM actually kept until it confirms the new span.
local function currentRun()
    local first, last
    for i, item in ipairs(plan) do
        if item.timer and item.hidden then return end
        if item.cd and not item.ph and not item.hidden then
            first, last = first or i, i
        end
    end
    if first then
        for i=first,last do
            if not plan[i].personal then return end
        end
    end
    return first, last
end

local function describe(key, icons, sd, bd, masked)
    local shared, custom = false, false
    local pending, timerID = false, nil
    local order = #icons > 0 and ns.cdmBarFrames[key]._cachedBuffOrder
    for _, icon in ipairs(icons) do
        local cd = icon.cooldownID
        local ph = icon._isPlaceholderFrame and S.owned(icon)
        if not valid(cd) or not (ph or (BuffIconCooldownViewer and icon.viewerFrame == BuffIconCooldownViewer)) then
            return nil, "mixed timers or non-aura icons"
        end
        local fc = ns._ecmeFC[icon]
        local rule = S.entries[cd]
        local info = placementInfo[cd] or S.info(cd)
        local display = publicSpell(icon, cd, info) or (rule and rule.sid)
        if not valid(display) then return nil, "unresolved viewer entry" end
        local full = S.nativeTimerLength(info, display)
        local nativeTimer = false
        if full then
            if rule or ph then return blockedBySpell(key, display, "native self-debuff timer") end
            -- Never draw a second copy while the viewer still owns the slot.
            nativeTimer = (masked and not (fc and fc._missingActiveHidden))
                or not canCentreTimer(icon, bd)
            if nativeTimer then timerID = display end
            if nativeTimer then S.trace("native_timer") end
        end
        -- The viewer gives summon timers priority over auras. Check only for
        -- a public timer record, never its contents. hasAura alone is unreliable.
        if not ph then
            local timer = icon.totemData
            if not secret(timer) and type(timer) == "table" then return blockedBySpell(key, display, "native summon timer") end
        end
        local unit = full and "player" or (rule and rule.unit or S.personalUnit(info, display))
        if not unit then return blockedBySpell(key, display, "personal friendly-target buff") end
        local sid = ph and display or S.viewerSettingsID(fc, display)
        local ss = S.resolve(icon,sid,sd,key)
        local mode = ss and ss.alwaysShow
        if mode == "missing" then return blockedBySpell(key, display, "Show When Missing") end
        if fc and (fc._cdStateShiftHidden or fc._cdStateHidden) then
            return blockedBySpell(key, display, "conditional visibility")
        end
        local hidden = not not (fc and fc._missingActiveHidden)
        if not ph and not hidden then pending = true end
        local fixed = mode == "on" or (ph and not rule)
        if rule and not fixed then shared = true end
        local token = "c" .. cd
        local pos = order and (order[token] or order[display]
            or (fc and valid(fc.spellID) and order[fc.spellID]))
        -- When a saved cooldown key changes, CDM can still locate the
        -- spell relative to custom buffs. Supply just the public IDs.
        if not pos and order and key == "buffs" and sd and sd.customSpellIDs
            and next(sd.customSpellIDs) and ns.ResolveBuffDisplaySortIndex then
            pos = ns.ResolveBuffDisplaySortIndex({frame={cooldownID=cd}, spellID=display}, order, true)
        end
        local item = planItem(#plan + 1, token, display, pos or (50000 + #plan), ss)
        item.cd = cd
        if full and not nativeTimer then
            item.source, item.full, fixed = icon, full, true
        end
        item.timer, item.hidden = nativeTimer, hidden
        if rule then item.sid = rule.sid end
        if rule and rule.equivalent then item.member = S.iconPair(rule, key, sd) end
        item.info, item.personal, item.unit = info, not rule, unit
        item.rule, item.fixed, item.ph = rule, fixed, ph and icon
    end
    -- CDM draws zero-duration custom buffs in an independent tail. Bring
    -- those same IDs into this row, leaving timed presets on the v2 path.
    if sd and sd.customSpellIDs and sd.assignedSpells and not ns._cdmSpecRebuildStale then
        -- CDM may never build a viewer order for a custom-only bar.
        if #icons == 0 and key == "buffs" and sd.buffDisplayOrder then
            order = {}
            for i, token in ipairs(sd.buffDisplayOrder) do order[token] = i end
        end
        for _, sid in ipairs(sd.assignedSpells) do
            if valid(sid) and sd.customSpellIDs[sid]
                and not (ns.SpecShowHiddenID and ns.SpecShowHiddenID(sid, sd, key)) then
                if sd.spellDurations and (sd.spellDurations[sid] or 0) > 0 then
                    return blockedBySpell(key, sid, "cast timer")
                end
                if not AC.bars or not AC.Anchor then return nil, "custom aura API" end
                local token = "s" .. sid
                local pos = order and (order[token] or order[sid]) or (60000 + #plan)
                local index = #plan+1
                while index > 1 and plan[index-1].pos > pos do index = index - 1 end
                local item = planItem(index, token, sid, pos, S.resolve(nil, sid, sd, key))
                local rule = S.custom[sid]
                if rule then
                    item.rule, item.unit = rule, rule.unit
                    if rule.equivalent then item.member = S.iconPair(rule, key, sd) end
                    shared = true
                end
                custom = true
            end
        end
    end
    if not shared then return nil, "Always Show" end
    if timerID then return nativeRun(key, bd, timerID, custom) end
    return true, nil, pending, custom
end

local function clearPlacementInfo()
    wipe(placementInfo)
end

S.flowPlan = {
    entries = plan,
    describe = describe,
    currentRun = currentRun,
    clear = clearPlan,
    clearPlacementInfo = clearPlacementInfo,
    timerLeft = timerLeft,
}
