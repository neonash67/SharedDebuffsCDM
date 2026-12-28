if EUI_CLIENT_BLOCKED then return end
-- Individual and grouped EUI Tracking Bars on Forever.
-- CDM still owns its viewer, frame placement and personal aura processing.
local _, S = ...
if S.failed then return end
local ns, E, AK = S.ns, EllesmereUI, S.AK
local slots, statuses, proxies, watched = {}, {}, {}, {}
local pendingOpacity = {}
local rejected = {}
local pendingLeaders
local firstPositionRetries = 3
local watcher, listening, preview, enabled, unavailable
local style = "SharedDebuffsCDM_Bar"
local waiting = "Waiting for EUI CDM"
local waitingPosition = "EUI CDM Default (waiting for bar position)"
local mismatch = "EUI CDM Default (use matching group dimensions and scale)"
local failed = "EUI CDM Default (shared display failed, try again outside combat)"

local function editing()
    return not not (ns._tbbPlaceholderMode or E._unlockActive)
end

local function wakeNative(bar)
    -- Both the full twin and the separate decimal timer cache the opacity.
    ns.TBBTimerTwin_Set(bar, false)
    ns.TBBTwin_Restyle(bar)
    if ns.WakeTBBTickIfParked then ns.WakeTBBTickIfParked() end
end

local function currentOpacity(index)
    local store = ns.GetTrackedBuffBars()
    local cfg = store and store.bars and store.bars[index]
    return cfg and cfg.opacity
end

local function restoreOpacity(bar, opacity)
    local index = watched[bar]
    if not index or _G["ECME_TBBWrap" .. index] ~= bar then
        pendingOpacity[bar] = nil
        return
    end
    -- A wrapper can become protected after it was masked. Retry on the
    -- next sync, leaving any intervening CDM opacity update alone.
    if bar:IsProtected() ~= false or E.IsSecret(bar._opacityTarget) then
        pendingOpacity[bar] = opacity
        return
    end
    pendingOpacity[bar] = nil
    if bar._opacityTarget == 0 then
        -- CDM reuses wrappers across profiles. Its new 0% setting looks
        -- exactly like our mask, even when this bar is no longer shared.
        local ok, configured = pcall(currentOpacity, index)
        if ok and not E.IsSecret(configured) and configured == 0 then opacity = 0 end
        bar._opacityTarget = opacity
        local idle = bar._tbbEngineMode and bar._tbbIdleHidden and not editing()
        bar:SetAlpha(idle and 0 or opacity)
        pcall(wakeNative, bar)
    end
end

local function suspend(slot)
    slot.proxy:SetAlpha(0)
    if slot.opacity then restoreOpacity(slot.bar, slot.opacity) end
    slot.opacity = nil
end

local function release(index)
    local slot = slots[index]
    if not slot then return end
    slots[index] = nil
    suspend(slot)
    if slot.container then
        pcall(AK.ReleaseContainer, slot.container)
        if slot.labels then
            for i=1,2 do pcall(slot.container.SetAuraSlotEnabled, slot.container, "name" .. i, false) end
        end
    end
    -- The engine can retain the initializer of a retired container.
    -- Its identity check still works without retaining artwork or settings.
    wipe(slot)
end

local function restore(members, reason)
    for _, index in ipairs(members) do
        release(index)
        statuses[index] = reason
    end
end

-- A temporarily unreadable origin isn't a failed binding. Give the native
-- group its display back, keeping the containers we can't rebuild in combat.
-- Already bound slots get one retry before waiting for a layout event.
local function waitForPosition(members, leader, previous)
    -- Initial placement can settle without a move after two unreadable
    -- frames. Keep zero as a marker so a persistent gap cannot restart us.
    if leader then
        local remaining = previous and previous[leader] or firstPositionRetries
        pendingLeaders = pendingLeaders or {}
        if remaining > 0 then
            remaining = remaining - 1
            watcher:Show()
        end
        pendingLeaders[leader] = remaining
    end
    for _, index in ipairs(members) do
        local slot = slots[index]
        if slot then
            slot.members = members
            if not slot.parked then
                slot.parked = true
                suspend(slot)
                watcher:Show()
            end
        end
        statuses[index] = waitingPosition
    end
end

local function display(slot)
    if not slot.opacity then return end
    local visible = not slot.blocked and not slot.error and slot.bound
    if slot.combatOnly then
        visible = visible and (InCombatLockdown() or (ns.CDMInCombat and ns.CDMInCombat()))
    end
    slot.proxy:SetAlpha(visible and slot.opacity or 0)
end

local function updateTarget(members, hostile)
    -- A stale member would also displace every following bar. Keep the
    -- entire chain hidden until all its containers have refreshed.
    local ok = true
    for _, index in ipairs(members) do
        local slot = slots[index]
        slot.proxy:SetAlpha(0)
        slot.blocked = not hostile
        if hostile then
            local refreshed, err = pcall(slot.container.UpdateAllAuras, slot.container)
            S.trace(refreshed and "bar_refresh" or "refresh_failed")
            if not refreshed then
                S.recordError("Tracking Bar target", err)
                ok = false
            end
        end
    end
    return ok
end

local function refreshTarget(members, hostile)
    local ok = updateTarget(members, hostile)
    for _, index in ipairs(members) do
        local slot = slots[index]
        slot.error = not ok
        display(slot)
    end
end

-- Smooth Bars lives on the profile, outside each bar's configuration.
-- Forever consumes the interpolation mode when registering the fill.
local function interpolation()
    local mode = Enum.StatusBarInterpolation
    if not mode then return end
    local smooth = ns.GetTBBSmoothSettings and ns.GetTBBSmoothSettings()
    return smooth and smooth.buffs == false and mode.Immediate or mode.ExponentialEaseOut
end

-- AuraKit's icon formatter caps tenths at 59 seconds. Tracking Bars allow
-- 1-120. Cache only engine rules, never a binding or the aura duration.
local decimalRules = {}
local function decimalFormatter(value)
    local rounding = Enum.NumericRuleFormatRounding
    if not (C_StringUtil and C_StringUtil.CreateNumericRuleFormatter
        and rounding and rounding.Up and rounding.Nearest) then return end
    local threshold = ns.TBBDecimalThreshold and ns.TBBDecimalThreshold(value)
        or math.max(1, math.min(120, math.floor((tonumber(value) or 5) + 0.5)))
    if decimalRules[threshold] ~= nil then return decimalRules[threshold] end

    local points = {{threshold=0, format="%.1f", rounding=rounding.Nearest}}
    local function band(start, format, components)
        points[#points+1] = {threshold=start, format=format, step=1,
            rounding=rounding.Up, components=components}
    end
    if threshold <= 59 then band(threshold, "%d") end
    -- Follow the CDM clock boundaries, including rounding up to a new unit.
    band(math.max(59, threshold) + 0.0001, "%d:%02d", {{div=60}, {mod=60}})
    band(3599.0001, "%dh", {{div=3600}})
    band(86399.0001, "%dd", {{div=86400}})
    local formatter = C_StringUtil.CreateNumericRuleFormatter()
    decimalRules[threshold] = pcall(formatter.SetBreakpoints, formatter, points) and formatter or false
    return decimalRules[threshold]
end

local function timerOptions(cfg)
    if not AK.BuildDurationTextOpts then return end
    local decimal = cfg.timerDecimals and decimalFormatter(cfg.timerDecimalThreshold)
    local formatter = decimal or (AK.GetDurationFormatter and AK.GetDurationFormatter(false))
    if formatter then return AK.BuildDurationTextOpts(formatter, nil, decimal and 0.05 or 0.1) end
end

local function bind(slot, button)
    if button.SetMouseClickEnabled then button:SetMouseClickEnabled(false) end
    if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(false) end
    if slot.flow then button:SetSize(slot.w, slot.h) else button:SetAllPoints(slot.proxy) end
    local cfg = slot.cfg
    local sb, timer, stacks, bg = S.makeBarArt(button, cfg, slot.w, slot.h, slot.member, slot.labels)
    local opts = {interpolation=slot.interpolation}
    if cfg.stackBasedBar and cfg.stackThresholdMaxEnabled then
        opts.minApplications = 0
        opts.maxApplications = math.max(1, math.floor(tonumber(cfg.stackThresholdMax) or 10))
        button:SetApplicationBar(sb, opts)
    else
        if Enum.StatusBarTimerDirection then opts.direction = Enum.StatusBarTimerDirection.RemainingTime end
        button:SetDurationBar(sb, opts)
    end
    if timer then
        local ok, options = pcall(timerOptions, cfg)
        assert(AK.SetDurationTextSafe(button, timer, ok and options or {}))
    end
    if stacks then button:SetApplicationCount(stacks, {}) end
    slot.art[button] = {fill=sb, background=bg}
end

-- Only these settings can be changed on existing art. Unknown settings
-- still rebuild. Store gradient channels by value in case a picker edits
-- the same colour table in place.
local colors = {fillR=true, fillG=true, fillB=true, fillA=true,
    bgR=true, bgG=true, bgB=true, bgA=true, bgGradientEnabled=true, bgGradientDir=true, textureBg=true}

local function rememberArt(slot, cfg)
    local saved = slot.snapshot
    wipe(saved)
    for k, v in pairs(cfg) do
        if k ~= "bgGradientColor" and k ~= "opacity" then saved[k] = v end
    end
    local c = cfg.bgGradientColor
    slot.gradientR, slot.gradientG = c and c.r, c and c.g
    slot.gradientB, slot.gradientA = c and c.b, c and c.a
end

local function newSlot(index, bar, cfg, unit, proxy, w, h, ids, signature, grow, gap, mode, member, others)
    local slot = {bar=bar, proxy=proxy, cfg=cfg, unit=unit, w=w, h=h, signature=signature, building=true,
        flow=grow ~= nil, combatOnly=S.barCombatOnly(cfg), member=member, others=others,
        interpolation=mode, snapshot={}, art={}}
    rememberArt(slot, cfg)
    slots[index] = slot
    proxy:SetAlpha(0)
    AK.styles[style] = AK.styles[style] or {width=1, height=1, noRegions=true}
    local function init(button)
        -- Forever initializes a batch of group buttons. Any failed binding
        -- invalidates the entire batch, even if later buttons would succeed.
        if slots[index] ~= slot or slot.bound == false then return end
        local ok, err = pcall(bind, slot, button)
        slot.bound = ok
        if not ok then S.recordError("Tracking Bar display", err) end
        if not slot.building then watcher:Show() end
    end
    local filters = {includeSpellIDs=ids}
    if others then filters.isFromPlayerOrPlayerPet = false end
    if grow then
        S.createBarFlow(slot, filters, init, grow, gap)
    else
        slot.container = AK.CreateContainerShell(proxy, {point={"CENTER", proxy, "CENTER"}})
        if member then S.addBarNames(slot) end
        AK.AddSlotToContainer(slot.container, {
            key="shared", style=style, candidateFilters=filters,
            filter={unit == "target" and "HARMFUL" or "HELPFUL"}, extraInit=init,
        })
        AK.FinishContainer(slot.container, unit)
    end
    slot.building = nil
    slot.blocked = unit == "target" and not S.enemy()
    return slot
end

local function reuseArt(slot, cfg)
    local saved = slot.snapshot
    local repaint = false
    for k, v in pairs(cfg) do
        if saved[k] ~= v and k ~= "opacity" and k ~= "bgGradientColor" then
            if not colors[k] then return false end
            repaint = true
        end
    end
    for k in pairs(saved) do
        if cfg[k] == nil then
            if not colors[k] then return false end
            repaint = true
        end
    end
    local c = cfg.bgGradientColor
    if repaint or slot.gradientR ~= (c and c.r) or slot.gradientG ~= (c and c.g)
        or slot.gradientB ~= (c and c.b) or slot.gradientA ~= (c and c.a) then
        -- Keep working auras during combat. The regen sync will retry the
        -- pending colours. Outside combat a denied repaint uses a new binding.
        if InCombatLockdown() then return true end
        if not AK.CanTouchButton then return false end
        for button in pairs(slot.art) do
            if not AK.CanTouchButton(button) then return false end
        end
        for _, art in pairs(slot.art) do
            S.paintBarColors(art.fill, art.background, cfg)
        end
        rememberArt(slot, cfg)
    end
    slot.cfg = cfg
    return true
end

local function moved(bar, resized)
    -- Native reflow moves followers as personal auras appear and expire.
    -- Their positions have no bearing on our layout.
    if not enabled then return end
    local index = watched[bar]
    local slot = slots[index]
    if (pendingLeaders and pendingLeaders[bar] ~= nil)
        or (resized and statuses[index] == mismatch and _G["ECME_TBBWrap" .. index] == bar)
        or (slot and slot.bar == bar and (resized or (slot.members and slot.members[1] == index))) then
        watcher:Show()
    end
end

local function observe(bar, index)
    if watched[bar] then return end
    hooksecurefunc(bar, "SetPoint", function(self) moved(self, false) end)
    bar:HookScript("OnSizeChanged", function(self) moved(self, true) end)
    watched[bar] = index
end

-- Check every wrapper before allocating any aura containers. A group can
-- finish resizing over several frames, with CDM in control in between.
local function measure(index, anchor)
    local bar = ns.GetTBBFrame(index)
    if not (bar and bar._tbbReady) then
        return nil, waiting
    end
    -- Only the EUI wrapper may be masked, never a Blizzard child or a
    -- protected/replaced frame. No saved CDM settings are changed.
    assert(bar == _G["ECME_TBBWrap" .. index] and bar:IsProtected() == false)
    assert(not E.IsSecret(bar._opacityTarget) and type(bar._opacityTarget) == "number")
    local proxy = proxies[index]
    local slot = slots[index]
    if not proxy then
        if InCombatLockdown() then return nil, "waiting for combat to end" end
        proxy = CreateFrame("Frame", nil, UIParent)
        proxies[index] = proxy
        proxy:EnableMouse(false)
        proxy:SetAlpha(0)
    end
    if not InCombatLockdown() then observe(bar, index) end
    -- CDM repositions followers based on personal casts. Only the first
    -- enabled wrapper is a stable origin, even when its own aura is absent.
    local x,y,w,h,scale = S.proxyRect(anchor or bar,proxy,proxy.sharedScale)
    if not x then
        if not anchor and (not slot or slot.bar ~= bar) and not InCombatLockdown() then
            return nil, waitingPosition, bar
        end
        return nil, waitingPosition
    end
    proxy.sharedScale = scale
    if anchor then
        local bw, bh = bar:GetSize()
        local bs, as = bar:GetEffectiveScale(), anchor:GetEffectiveScale()
        assert(not E.IsSecret(bw) and not E.IsSecret(bh) and not E.IsSecret(bs) and not E.IsSecret(as))
        if math.abs(bw - w) > 0.01 or math.abs(bh - h) > 0.01
            or bs ~= as then
            return nil, mismatch
        end
    end
    return {bar=bar, x=x, y=y, w=w, h=h}
end

local function viewerInfo(cfg)
    local frame = ns.FindTBBChild(cfg)
    if not frame or not S.valid(frame.cooldownID) then return end
    if ns.CDM_LinkedAuraBarFull and ns.CDM_LinkedAuraBarFull(frame) then
        return nil, nil, true
    end
    local info = S.info(frame.cooldownID)
    local canonical = ns.GetCanonicalSpellIDForFrame and ns.GetCanonicalSpellIDForFrame(frame)
    return info, canonical
end

local function resolveFilter(index, cfg, rect, claimed)
    local ids, signature
    local member = rect.member
    if InCombatLockdown() then
        -- Viewer identities can be restricted. Keep the last verified
        -- filter until the combat-exit refresh can safely rebuild it.
        local slot = slots[index]
        if not slot then return "waiting for combat to end" end
        ids, signature = slot.ids, slot.signature
    else
        local info, canonical
        if claimed then
            local ok, data, id, native = pcall(viewerInfo, cfg)
            if native then return "uses a native EUI CDM timer" end
            if ok then info, canonical = data, id
            else S.recordError("Tracking Bar viewer", data) end
        end
        if S.needsNativeTimer(info, cfg.spellID) or (S.valid(canonical) and S.needsNativeTimer(nil, canonical)) then
            return "uses a native EUI CDM timer"
        end
        if member then
            ids, signature = member.candidates, member.signature
        else
            ids, signature = S.filters(cfg.spellID, cfg.baseSpellID, info, canonical, claimed)
        end
    end
    rect.ids, rect.signature = ids, signature
end

local function prepare(index, cfg, unit, grow, gap, rect, mode)
    local bar, x, y, w, h = rect.bar, rect.x, rect.y, rect.w, rect.h
    local proxy, slot = proxies[index], slots[index]
    local member, ids, signature = rect.member, rect.ids, rect.signature
    if slot and (slot.bar ~= bar or slot.unit ~= unit or slot.w ~= w or slot.h ~= h
        or slot.flow ~= (grow ~= nil) or slot.signature ~= signature or slot.member ~= member or slot.others ~= rect.others
        or (slot.interpolation ~= mode and not InCombatLockdown())
        or proxy:GetFrameStrata() ~= bar:GetFrameStrata() or not reuseArt(slot,cfg)) then
        release(index)
        slot = nil
    end
    if not slot and InCombatLockdown() then
        return nil, "waiting for combat to end"
    end
    if not slot or slot.x ~= x or slot.y ~= y then
        proxy:ClearAllPoints()
        proxy:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
    end
    if not slot then
        proxy:SetSize(w,h)
        proxy:SetFrameStrata(bar:GetFrameStrata())
        proxy:SetFrameLevel(bar:GetFrameLevel() + 12)
        -- A failed label registration can leave permanent engine frames.
        -- Reuse the binding failure path and retry only on an explicit edit.
        local ok, created = pcall(newSlot, index, bar, cfg, unit, proxy, w, h, ids, signature, grow, gap, mode, member, rect.others)
        if not ok then
            rejected[cfg] = true
            S.recordError("Tracking Bar binding", created)
            return nil, failed
        end
        slot = created
        slot.ids = ids
        S.trace("bar_created")
    elseif slot.opacity and cfg.opacity == 0 and bar._opacityTarget == 0 then
        -- A deliberate zero looks just like our native mask.
        slot.opacity = 0
    end
    slot.x, slot.y = x, y
    if slot.bound == false then
        rejected[cfg] = true
        return nil, failed
    end
    if not slot.bound then return nil, "waiting for the aura slot" end
    return slot
end

local function claim(slot)
    local bar = slot.bar
    if not slot.opacity or bar._opacityTarget ~= 0 then
        if ns._motion and ns._motion.Settle then ns._motion.Settle(bar) end
        slot.opacity = bar._opacityTarget
        bar._opacityTarget = 0
        bar:SetAlpha(0)
        wakeNative(bar)
        return true
    end
end

local function sync(members, bars, claimed)
    local first = members[1]
    local grow, gap, unit, combatOnly
    local equivalents, others
    for _,index in ipairs(members) do
        local cfg = bars[index]
        local source, why, paired, excludeMine = S.barSource(cfg, index)
        if not source then return why or "EUI CDM Default until all enabled group members use the same source" end
        if paired then
            equivalents = equivalents or {}
            equivalents[index] = assert(S.pairMember(cfg.spellID))
        elseif excludeMine then
            others = others or {}
            others[index] = true
        end
        if rejected[cfg] then return failed end
        if S.barShowsTimer(cfg) and type(AK.SetDurationTextSafe) ~= "function" then
            return "EUI CDM Default (AuraKit timer text API unavailable)"
        end
        local gated = S.barCombatOnly(cfg)
        if unit and (source ~= unit or gated ~= combatOnly) then
            return "EUI CDM Default (use matching group source and visibility)"
        end
        unit, combatOnly = source, gated
    end
    if #members > 1 then
        if not (ns.TBBGroupGrow and ns.TBBGroupSpacing and S.createBarFlow and S.placeBarFlow
            and type(AK.AddGroupToContainer) == "function") then
            return "EUI CDM Default (group layout API unavailable)"
        end
        local gid = ns.TBBBarGroupID(bars[first])
        grow, gap = ns.TBBGroupGrow(gid):upper(), ns.TBBGroupSpacing(gid)
        assert(type(gap) == "number")
    end
    local rects, anchor = {}
    local covered = grow and {}
    for _,index in ipairs(members) do
        local rect, why, pending = measure(index, anchor)
        if not rect then return why, pending end
        rect.member = equivalents and equivalents[index]
        rect.others = others and others[index]
        local reason = resolveFilter(index, bars[index], rect, claimed)
        if reason then return reason end
        -- All members use the same unit. Compare actual aura filters before
        -- allocating or masking anything, including narrower paired filters.
        if covered then
            for id in pairs(rect.ids) do
                if covered[id] then return "Group aura filters overlap" end
                covered[id] = true
            end
        end
        rects[index] = rect
        anchor = anchor or rect.bar
    end
    local mode = interpolation()
    local resuming, stale, relink, previousContainer
    for _,index in ipairs(members) do
        local slot, why = prepare(index, bars[index], unit, grow, gap, rects[index], mode)
        if not slot then return why end
        if slot.parked then resuming = true end
        if slot.error then stale = true end
        if grow and (slot.grow ~= grow or slot.flowGap ~= gap or slot.previous ~= previousContainer) then
            relink = true
        end
        previousContainer = slot.container
    end
    if relink then
        -- Break the entire old chain before attaching any new links. Moving
        -- the origin alone already moves all followers through their anchors.
        for _,index in ipairs(members) do slots[index].container:ClearAllPoints() end
        local previous
        for _,index in ipairs(members) do
            local slot = slots[index]
            S.placeBarFlow(slot, previous, grow, gap)
            slot.grow, slot.previous = grow, previous and previous.container
            previous = slot
        end
    end
    -- Parked slots skipped target events. Refresh the complete chain before
    -- claiming it, including any newly joined members.
    if resuming and unit == "target" then stale = not updateTarget(members, S.enemy()) end
    -- Commit only after every member and every link succeeded. Wait a
    -- frame for CDM's native timer twins to reflect the new opacity.
    local changed = false
    for _,index in ipairs(members) do
        local slot = slots[index]
        -- The leader handles retries even if it was replaced since the fault.
        slot.members, slot.parked, slot.error = members, nil, stale
        if claim(slot) then changed = true end
    end
    for _,index in ipairs(members) do
        local slot = slots[index]
        if changed or stale then slot.proxy:SetAlpha(0) else display(slot) end
    end
    if changed then watcher:Show() end
end

local function stop()
    for index in pairs(slots) do release(index) end
end

local function settleCombatExit()
    if not enabled or InCombatLockdown() or (ns.CDMInCombat and ns.CDMInCombat()) then return end
    for _, slot in pairs(slots) do
        if slot.combatOnly and slot.opacity then slot.proxy:SetAlpha(0) end
    end
end

local function onEvent(_, event)
    if not enabled then
        if next(pendingOpacity) then S.refreshBars() end
        return
    end
    if event == "SPELLS_CHANGED" or event == "COOLDOWN_VIEWER_DATA_LOADED"
        or event == "COOLDOWN_VIEWER_TABLE_HOTFIXED" or event == "COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED" then
        if not InCombatLockdown() then watcher:Show() end
        return
    end
    if event == "PLAYER_ENTERING_WORLD" or event == "UI_SCALE_CHANGED" then
        S.refreshBars(true)
    end
    local hostile = S.enemy()
    local exiting = event == "PLAYER_REGEN_ENABLED" and ns.CDMInCombat and ns.CDMInCombat()
    for index, slot in pairs(slots) do
        -- CDM 10.2.3 clears its combat flag after 0.1s. Recheck once,
        -- even when the native timer tick has gone to sleep.
        if exiting and slot.combatOnly then
            C_Timer.After(0.15, settleCombatExit)
            exiting = false
        end
        if slot.parked then
            if event == "PLAYER_TARGET_CHANGED" then watcher:Show() end
        elseif slot.unit == "target" and slot.members and slot.members[1] == index then
            local force = event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_ENTERING_WORLD"
                or (slot.error and event == "PLAYER_REGEN_ENABLED")
            if force or slot.blocked ~= not hostile then
                local ok, err = pcall(refreshTarget, slot.members, hostile)
                if not ok then
                    S.recordError("Tracking Bar refresh", err)
                    restore(slot.members, failed)
                end
            end
        end
    end
    if event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED" then watcher:Show() end
end

local function onBuild()
    if enabled or next(pendingOpacity) then S.refreshBars() end
end

local function onTick()
    -- One flag comparison per native pass. No frame writes on steady ticks.
    if enabled and preview ~= editing() then S.refreshBars() end
end

local function install()
    watcher = CreateFrame("Frame")
    watcher:Hide()
    watcher:SetScript("OnUpdate", function(self)
        self:Hide()
        if enabled or next(pendingOpacity) then S.refreshBars(true) end
    end)
    watcher:SetScript("OnEvent", onEvent)
    hooksecurefunc(ns, "BuildTrackedBuffBars", onBuild)
    hooksecurefunc(ns, "UpdateTrackedBuffBarTimers", onTick)
    hooksecurefunc(ns, "TBBTwin_Restyle", function(bar)
        if enabled and slots[watched[bar]] and not E.IsSecret(bar._opacityTarget)
            and bar._opacityTarget ~= 0 then watcher:Show() end
    end)
end

local function listen()
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
    watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
    watcher:RegisterEvent("UI_SCALE_CHANGED")
    watcher:RegisterEvent("PLAYER_TARGET_CHANGED")
    watcher:RegisterEvent("SPELLS_CHANGED")
    watcher:RegisterEvent("COOLDOWN_VIEWER_DATA_LOADED")
    watcher:RegisterEvent("COOLDOWN_VIEWER_TABLE_HOTFIXED")
    watcher:RegisterEvent("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED")
    watcher:RegisterUnitEvent("UNIT_FLAGS","target","player")
    watcher:RegisterUnitEvent("UNIT_FACTION","target","player")
    listening = true
end

local function shutdown()
    pendingLeaders = nil
    stop()
    if watcher then
        watcher:Hide()
        watcher:UnregisterAllEvents()
        if next(pendingOpacity) then
            watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
            if listening then watcher:Show() end -- one retry after the final opt-out
        end
    end
    listening, preview = nil, nil
end

local function reserve(claimed, id)
    if not S.valid(id) then return end
    claimed[id] = true
    if ns.CdmAddAuraID then ns.CdmAddAuraID(claimed, id) end
end

local function synchronize()
    -- Only eligible leaders can carry their retry budget into the next pass.
    local previous = pendingLeaders
    pendingLeaders = nil
    wipe(statuses)
    for bar,opacity in pairs(pendingOpacity) do restoreOpacity(bar, opacity) end
    if not enabled then return shutdown() end
    if not watcher then install() end
    if not listening then listen() end
    local profile = ns.ECME.db and ns.ECME.db.profile
    preview = editing()
    if profile and profile.cdmBars and profile.cdmBars.useBlizzardBuffBars then return stop() end
    if preview then
        -- Keep the same slot while CDM draws its own preview.
        for _,slot in pairs(slots) do if slot.opacity then suspend(slot) end end
        return
    end
    local store = ns.GetTrackedBuffBars()
    local bars = store and store.bars or {}
    for index in pairs(slots) do if not bars[index] then release(index) end end
    local groups = {}
    local claimed = not InCombatLockdown() and ns.FindTBBChild and {}
    for index,cfg in ipairs(bars) do
        if cfg.enabled == false then
            release(index)
        else
            -- Reserve explicit spells even on native and multi-spell bars
            -- before applying any inferred viewer links to shared bars.
            if claimed and cfg.trackType ~= "cooldown" then
                reserve(claimed, cfg.spellID)
                reserve(claimed, cfg.baseSpellID)
                if type(cfg.spellIDs) == "table" then
                    for _, id in ipairs(cfg.spellIDs) do reserve(claimed, id) end
                end
            end
            local gid = ns.TBBBarGroupID(cfg)
            local key = gid == 0 and cfg or gid
            local members = groups[key] or {}
            groups[key] = members
            members[#members+1] = index
        end
    end
    for _,members in pairs(groups) do
        local ok, reason, pending = pcall(sync, members, bars, claimed)
        if not ok then S.recordError("Tracking Bar group", reason) end
        if ok and reason == waitingPosition then
            waitForPosition(members, pending, previous)
        elseif not ok or reason then
            restore(members, ok and reason or failed)
        end
    end
end

function S.refreshBars(automatic)
    -- A rejected binding creates permanent frames before it fails. Let a
    -- rebuild or explicit edit retry it, never a combat edge or layout tick.
    if not automatic then wipe(rejected) end
    unavailable = nil
    if ns._euisdTBBEngine or ns._euisdTBBTick then
        unavailable = "restore the original EUI CDM files first"
    elseif not (ns.GetTBBFrame and ns.TBBTimerTwin_Set and ns.TBBTwin_Restyle
        and ns.BuildTrackedBuffBars and ns.UpdateTrackedBuffBarTimers and ns.GetTrackedBuffBars
        and AK.CreateContainerShell and AK.AddSlotToContainer and AK.FinishContainer and AK.ReleaseContainer) then
        unavailable = "unsupported EUI CDM or AuraKit version"
    end
    enabled = not S.failed and not unavailable and S.hasBarChoices()
    local ok, err = pcall(synchronize)
    if not ok then
        S.recordError("Tracking Bars", err)
        enabled, unavailable = false, failed
        shutdown()
    end
end

function S.barStatus(index, cfg)
    local slot = slots[index]
    if unavailable then return unavailable end
    if cfg then
        local guidance = S.barGuidance(cfg, index)
        if guidance then return guidance end
    end
    if preview then
        -- CDM draws the preview, so sync hasn't populated group diagnostics.
        local _, reason = S.barSource(cfg, index)
        return reason or "EUI CDM preview"
    end
    if statuses[index] then return statuses[index] end
    if slot and slot.error then return "target refresh failed, switch targets" end
    if slot and slot.bound then return "shared" end
    return waiting
end
