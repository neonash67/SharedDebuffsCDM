if EUI_CLIENT_BLOCKED then return end
-- Single-row layout for the Forever cooldown viewer. Only the CDM bar's
-- public rectangle is measured. The engine lays out the aura groups and
-- positions the downstream cells, even while their contents are secret.
local _, S = ...
if S.failed then return end
local E, ns, AK, AC = EllesmereUI, S.ns, S.AK, S.AC
local valid, secret = S.valid, E.IsSecret
local rows, masks, issues = {}, {}, {}
local planner = S.flowPlan
if not planner then return end
local plan, timerLeft = planner.entries, planner.timerLeft
local generation = 0
S.masking, S.flowIssues = masks, issues
local groupKey = "aura"
local template = "DisableUntrustedLayoutScriptsTemplate"

local function reason(bd)
    if not S.eligible(bd) or bd.barType ~= "buffs" then return "hosted icon" end
    if bd.hidePlaceholderIcon or bd.showInactiveBuffIcons then return "bar keeps slots" end
    if (bd.numRows or 1) ~= 1 or bd.verticalOrientation then return "multi-row or vertical" end
    if bd.anchorTo == "mouse" then return "cursor tracking" end
    local g = bd.growDirection or "CENTER"
    if g ~= "CENTER" and g ~= "LEFT" and g ~= "RIGHT" then return "growth direction" end
    local id = "CDM_" .. bd.key
    if (E.GetWidthMatchTarget and E.GetWidthMatchTarget(id)) or
       (E.GetHeightMatchTarget and E.GetHeightMatchTarget(id)) then return "size matching" end
    if not (AK.CreateContainerShell and AK.AddGroupToContainer and AK.FinishContainer
        and AK.SetContainerPadding and AC.SnapPx and ns.IsPlaceholderRenderHidden
        and ns._missingFlipBars and ns.CDMApplyVisibility) then return "EUI CDM layout API unavailable" end
end

-- Keep the entire chain off both the bar and the Blizzard viewer. In
-- particular do not attach a layout callback to a restricted rectangle.
local function createRow(key)
    local root = CreateFrame("Frame", nil, UIParent)
    root:SetSize(1, 1)
    root:SetPoint("CENTER", UIParent, "CENTER")
    root:SetAlpha(0)
    root:EnableMouse(false)
    local row = {key=key, root=root, pool={}, order={}, seen={}, ph={}, parts={}}
    rows[key] = row
    return row
end

local function guideInit(btn)
    btn:SetSize(1, 1)
    if btn.SetMouseClickEnabled then pcall(btn.SetMouseClickEnabled,btn,false) end
    if btn.EnableMouseMotion then pcall(btn.EnableMouseMotion,btn,false) end
end

-- One visible group per entry. Its right padding keeps its empty width
-- exactly 1, so the next anchor cancels it. A populated group contributes
-- one icon plus spacing, no matter how many copies match the filter.
local function makeGroup(row, cell, advance, guide)
    local c = AK.CreateContainerShell(row.root, {point={"TOPLEFT",row.root,"TOPLEFT"}})
    assert(c and c.SetFlowLayoutPadding and c.SetAuraGroupEnabled and
        c.SetAuraGroupLayout and c.SetAuraGroupCandidateFilters, "Missing Forever group API")
    c:SetAlpha(0)
    c:SetFlowLayoutPadding(0, 1, 0, 0)
    local layout = {elementWidth=advance, elementHeight=row.h}
    local filter = cell.filter
    if guide then
        -- This unpainted flow represents the amount by which the starting
        -- edge moves left. No script ever queries its size or the buttons.
        c:AddAuraGroup(groupKey, AK.Filter(unpack(filter)), {
            candidateFilters={includeSpellIDs=cell.candidates}, maxFrameCount=1,
            initializeFrame=guideInit, layout=layout,
        })
    else
        c:SetFrameLevel(row.root:GetFrameLevel()+5)
        AK.AddGroupToContainer(c, {
            key=groupKey, filter=filter, maxFrameCount=1,
            candidateFilters={includeSpellIDs=cell.candidates}, layout=layout,
            style=cell.style, extraInit=S.initIcon,
        })
    end
    AK.FinishContainer(c, cell.unit)
    return {frame=c, sig=cell.candidateSig, advance=advance, height=row.h, on=true}
end

local function syncGroup(g, cell, advance, height)
    local c = g.frame
    if g.sig ~= cell.candidateSig then
        g.sig = nil
        c:SetAuraGroupCandidateFilters(groupKey, {includeSpellIDs=cell.candidates})
        g.sig = cell.candidateSig
    end
    if g.advance ~= advance or g.height ~= height then
        c:SetAuraGroupLayout(groupKey, {elementWidth=advance, elementHeight=height})
        g.advance, g.height = advance, height
    end
end

local function enable(g, on)
    if not g or g.on == on then return end
    if g.timer then
        if on and not g.source then return end
        g.frame:SetShown(on)
        g.on = on
        if not on then g.source, g.expiry = nil, nil end
        return
    end
    -- Forever refreshes auras inside the setter. If that refresh fails
    -- after the toggle, retry must set the state explicitly.
    g.on = nil
    g.frame:SetAuraGroupEnabled(groupKey, on)
    g.on = on
end

local function hideIdle(cell)
    if cell.backStyle then
        cell.back:SetAlpha(0)
        cell.backStyle = nil
    end
end

-- An explicit CDM "Always Show" still needs its inactive art.
-- This is a normal texture on our own frame below the engine-drawn aura.
local function idleArt(row, cell, bd, ss)
    if not cell.fixed or bd.onlyShowNumbers then
        return hideIdle(cell)
    end
    local style = AK.styles[cell.style]
    local cd = style.cdm
    local file = cd.fixedIcon or C_Spell.GetSpellTexture(cell.sid)
    local grey = bd.desaturateInactiveBuffs ~= false
    if ss and ss.desatInactive == "off" then grey = false end
    if ss and ss.desatInactive == "on" then grey = true end
    -- Styles are replaced when geometry, crop, scale or border changes.
    -- The spell texture and inactive tint can change independently.
    local publicFile = not secret(file) and file or nil
    if publicFile and cell.backStyle == style and cell.backFile == publicFile and cell.grey == grey then return end
    if not cell.back then
        local f = CreateFrame("Frame", nil, row.root, template)
        f:SetAlpha(0)
        f:EnableMouse(false)
        f:SetFrameLevel(row.root:GetFrameLevel()+1)
        f:SetPoint("TOPLEFT", cell.draw.frame, "TOPLEFT")
        cell.edge = f:CreateTexture(nil, "BACKGROUND")
        cell.edge:SetAllPoints(f)
        cell.art = f:CreateTexture(nil, "ARTWORK")
        cell.back = f
    end
    cell.back:SetSize(row.w,row.h)
    cell.edge:SetColorTexture(cd.brdR,cd.brdG,cd.brdB,cd.brdA)
    local inset = (cd.brdSize or 1) * ((E.PP and E.PP.mult) or 1)
    cell.art:ClearAllPoints()
    cell.art:SetPoint("TOPLEFT",cell.back,"TOPLEFT",inset,-inset)
    cell.art:SetPoint("BOTTOMRIGHT",cell.back,"BOTTOMRIGHT",-inset,inset)
    cell.art:SetTexture(file)
    local z = cd.zoom or 0.08
    if style.texCoord then cell.art:SetTexCoord(unpack(style.texCoord))
    else cell.art:SetTexCoord(z,1-z,z,1-z) end
    cell.art:SetDesaturated(grey)
    cell.back:SetAlpha(1)
    cell.backStyle, cell.backFile, cell.grey = style, publicFile, grey
end

local function park(cell, missing)
    S.parkGlows(cell, missing and cell.filter[2] == "PLAYER")
    if not cell.live and not (cell.draw and cell.draw.on) then return end
    cell.live = false
    cell.rule = nil
    cell.draw.frame:SetAlpha(0)
    hideIdle(cell)
    enable(cell.draw, false)
    enable(cell.guide, false)
end

local function filters(cell, sid, display, info, member)
    if cell.gen == generation and cell.sid == sid and cell.display == display and cell.member == member then return end
    S.iconFilters(cell, member, sid, display, info)
    cell.sid, cell.display, cell.gen = sid, display, generation
end

local function paintTimer(g, now)
    local source = g.source
    if not source or not valid(source.cooldownID) or source.cooldownID ~= g.cd then return end
    local shown = source:IsShown()
    if secret(shown) or not shown then return end
    local left, data = timerLeft(source, now)
    if not left then return end
    local d = g.timer
    -- Secret application counts pass straight to the font string. Never
    -- compare, store or format them, including on a change of stacks.
    local count = data.applications
    if not g.noStacks and (secret(count) or (type(count) == "number" and count >= 2)) then
        d.stack:SetText(count)
    else
        d.stack:SetText("")
    end
    local seconds = math.floor(left)
    if g.seconds ~= seconds then
        d.duration:SetText(seconds)
        g.seconds = seconds
    end
    local expiry = now + left
    if not g.expiry or math.abs(expiry - g.expiry) > 0.02 then
        local full = math.max(left, g.full)
        d.cooldown:SetCooldown(expiry - full, full)
        g.expiry = expiry
    end
    return true
end

local function bindTimer(cell, item, row)
    local g = cell.draw
    if not g then
        local host = CreateFrame("Frame", nil, row.root, template)
        host:Hide()
        host:SetFrameLevel(row.root:GetFrameLevel()+5)
        g = {frame=host, on=false}
        local button, data = AK.CreateStyledCell(host, cell.style, S.initIcon)
        button:SetAllPoints(host)
        button:EnableMouse(false)
        g.timer = data
        -- Run only on visible timer cells. The cooldown widget animates
        -- its own swipe between checks. Expiry retires this watcher too.
        host:SetScript("OnUpdate", function()
            if not g.source then return end
            local now = GetTime()
            if now < g.nextCheck then return end
            g.nextCheck = now + 0.05
            local ok, live = pcall(paintTimer, g, now)
            if ok and live then return end
            S.trace("timer_retired")
            enable(g, false)
            ns.QueueReanchor()
        end)
        cell.draw = g
    end
    g.frame:SetSize(row.w, row.h)
    g.source, g.cd, g.full = item.source, item.cd, item.full
    -- Death Wish's public spell and linked-effect IDs never use stacks.
    -- Decide from configuration without inspecting its restricted count.
    g.noStacks = item.display == 12328 or item.display == 1337225
    g.timer.icon:SetTexture(C_Spell.GetSpellTexture(item.display))
    local now = GetTime()
    g.nextCheck = now + 0.05
    if not paintTimer(g, now) then
        g.source = nil
        return false
    end
    S.trace(g.noStacks and "wish_hidden" or "stack_enabled")
    enable(g, true)
    return true
end

local function addCell(row, item)
    local rule, sid, ss = item.rule, item.sid, item.ss
    local mine = item.personal
    local unit = item.unit or "player"
    local id = item.token .. ":" .. unit .. (item.source and ":timer" or mine and ":own" or "")
    if row.seen[id] then return false end
    row.seen[id] = true
    local cell = row.pool[id]
    if not cell then
        local filter = {unit == "target" and "HARMFUL" or "HELPFUL"}
        -- Keep both personal buffs and debuffs personal. CDM's independent
        -- custom-spell strip uses HELPFUL alone and keeps that behavior.
        if mine then filter[2] = "PLAYER" end
        if mine and unit == "player" then filter[3] = "INCLUDE_NAME_PLATE_ONLY" end
        cell = {unit=unit, filter=filter,
            style="SharedDebuffsCDM:flow:" .. row.key .. ":" .. id}
        row.pool[id] = cell
    end
    local bd = row.bd
    filters(cell, sid, item.display, item.info, item.member)
    local style, stamp = S.styleFor(bd, ss, row.key, row.w, row.h, cell.stamp, row)
    if style then
        AK.styles[cell.style] = style
        if cell.draw then AK.RestyleSoon(cell.style) end
        cell.stamp = stamp
    end
    cell.fixed, cell.rule = item.fixed, rule
    if item.source then
        if not bindTimer(cell, item, row) then return end
        row.hasTimer = true
    elseif not cell.draw then
        cell.draw = makeGroup(row, cell, row.step, false)
    else
        syncGroup(cell.draw, cell, row.step, row.h)
    end
    -- Around a native run, grow the prefix left and the suffix right.
    cell.shift = row.split and (#row.order < row.split and 1 or 0) or row.align
    if cell.shift > 0 and not item.fixed then
        local delta = cell.shift * row.step
        if not cell.guide then cell.guide = makeGroup(row, cell, delta, true)
        else syncGroup(cell.guide, cell, delta, row.h) end
    end
    if not item.source then idleArt(row, cell, bd, ss) end
    S.syncGlows(cell, row.root, cell.draw.frame, item.cd, bd, ss, row.w, row.h)
    cell.live = true
    row.order[#row.order+1] = cell
    return cell
end

-- All widths below are settings, never measurements of the aura containers.
-- Cells advance to the right in CDM list order. For centred bars, the first
-- cell starts half a row to the left of the centre. LEFT uses a full row.
local function arrange(row, hostile)
    local root, order = row.root, row.order
    -- Release old edges first. A drag that reverses two icons must never
    -- create even a temporary cyclic anchor.
    for _, cell in pairs(row.pool) do
        if cell.draw then
            cell.draw.frame:ClearAllPoints()
            if cell.guide then cell.guide.frame:ClearAllPoints() end
            if not cell.live then
                cell.draw.frame:SetPoint("TOPLEFT",root,"TOPLEFT")
                if cell.guide then cell.guide.frame:SetPoint("TOPLEFT",root,"TOPLEFT") end
            end
        end
    end
    local origin, offset = root, row.split and 0 or row.align * row.gap
    for _, cell in ipairs(order) do
        local allowed = cell.unit ~= "target" or hostile
        cell.allowed = allowed
        enable(cell.draw, allowed)
        cell.draw.frame:SetAlpha(allowed and 1 or 0)
        if cell.fixed then offset = offset - cell.shift * row.step end
        if cell.guide then
            local use = cell.shift > 0 and not cell.fixed and allowed
            enable(cell.guide, use)
            if use then
                cell.guide.frame:SetPoint("TOPRIGHT",origin,"TOPLEFT",1,0)
                origin = cell.guide.frame
            else
                cell.guide.frame:SetPoint("TOPLEFT", root, "TOPLEFT")
            end
        end
    end
    local edge = "TOPLEFT"
    for index, cell in ipairs(order) do
        if row.split and index == row.split + 1 then
            origin, edge, offset = root, "TOPLEFT", row.span * row.step
        end
        local f = cell.draw.frame
        f:SetPoint("TOPLEFT", origin, edge, offset, 0)
        if cell.fixed then
            offset = offset + row.step
        elseif cell.allowed then
            origin, edge, offset = f, "TOPRIGHT", -1
        end
    end
    row.hostile = hostile
end

local function syncTail(key, tail)
    local r = rows[key]
    if r and r.active and r.custom and tail and tail.holder then
        r.muted = tail.holder
        tail.holder:SetAlpha(0)
    end
end

local tailHooked
local function muteTail(row, on)
    if on and not tailHooked then
        hooksecurefunc(AC, "Anchor", syncTail)
        tailHooked = true
    end
    local tail = AC.bars and AC.bars[row.key]
    local current = tail and tail.holder
    if row.muted and (not on or row.muted ~= current) then
        local old = row.muted
        row.muted = nil
        if old == current then
            old:SetAlpha(row.bar._visHidden and 0 or ns.EffectiveBarAlpha(row.bd))
        end
    end
    if on and current then
        current:SetAlpha(0)
        row.muted = current
    end
end

local function place(row, keepCentre)
    local bar, bd, root = row.bar, row.bd, row.root
    local profile = ns.ECME.db and ns.ECME.db.profile
    if not row.active or not (profile and profile.cdmBars and profile.cdmBars.enabled)
        or ns.cdmBarFrames[row.key] ~= bar or ns.barDataByKey[row.key] ~= bd
        or not bd.enabled or bar._visHidden or not bar:IsVisible() then
        root:SetAlpha(0)
        return
    end
    local l, b, w, h, scale = S.proxyRect(bar, root, row.scale)
    if not l then
        -- The first rect during a timer resize can be unavailable. Keep the
        -- existing centre only until the already scheduled placement check.
        if not keepCentre then root:SetAlpha(0) end
        return
    end
    row.scale = scale
    local x = l + (row.split and row.before * row.step or row.align * w)
    local y = b + (h + row.h) / 2
    if row.x ~= x or row.y ~= y then
        root:ClearAllPoints()
        root:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
        row.x, row.y = x, y
    end
    muteTail(row, row.custom)
    root:SetAlpha(ns.EffectiveBarAlpha(bd))
end

-- Stop asking CDM to suppress this bar before touching any widgets.
-- A failed SetPoint may have left the root without an anchor.
local function release(key)
    local masked = masks[key]
    masks[key] = nil
    local row = rows[key]
    if row then
        row.active, row.pending, row.restyle = false, nil, nil
        row.x, row.y, row.signature = nil, nil, nil
        pcall(row.root.SetAlpha, row.root, 0)
        pcall(muteTail, row, false)
        row.bar, row.bd = nil, nil
        for _, cell in pairs(row.pool) do pcall(park, cell) end
        wipe(row.order)
        wipe(row.ph)
    end
    if masked then ns.QueueReanchor() end
end

function S.stopFlow()
    planner.clearPlacementInfo()
    wipe(masks)
    wipe(issues)
    for key in pairs(rows) do release(key) end
    for _, rec in pairs(S.entries) do rec.packed = nil end
end

-- A recovery pass must never request its own retry. Only an external
-- event can spend the one automatic attempt, and only a commit renews it.
function S.retryFlow()
    if not next(issues) or S.fixed or S.failed or InCombatLockdown() then return end
    local retry = false
    for _, issue in pairs(issues) do
        if issue.retry == "waiting" then
            issue.retry = "trying"
            retry = true
        end
    end
    if retry then ns.QueueReanchor() end
end

local function fallback(key, err, transient)
    S.trace("layout_failure")
    local why = not secret(err) and type(err) == "string" and err or "layout unavailable"
    local issue = {message = "Fixed Layout. " .. why}
    if transient and not issues[key] then
        issue.retry = "waiting"
        if InCombatLockdown() then S.afterCombat.Defer("layout", S.retryFlow) end
    end
    if not issues[key] then S.say(S.barName(key) .. " - " .. issue.message, "warning") end
    issues[key] = issue
    release(key)
end

local function prepare(row, bd, bar, custom, first, last, pending)
    row.restyle, row.baseStyle = nil, nil
    row.bar, row.bd, row.custom = bar, bd, custom
    row.growth, row.size, row.spacing = bd.growDirection, bd.iconSize, bd.spacing
    row.align = bd.growDirection == "RIGHT" and 0 or (bd.growDirection == "LEFT" and 1 or 0.5)
    local raw = bd.iconSize or 36
    row.w, row.h = AC.SnapPx(raw), AC.SnapPx(raw)
    if bd.iconShape == "cropped" and ns.CdmCropFactor then
        row.h = AC.SnapPx(math.floor(raw * ns.CdmCropFactor(bd) + 0.5))
    end
    row.gap = AC.SnapPx(bd.spacing or 2)
    row.step = row.w + row.gap
    if row.step <= 0 or row.h <= 0 then return false end
    local strata = bd.barStrata or "MEDIUM"
    if row.strata ~= strata then
        row.root:SetFrameStrata(strata)
        row.root:SetFrameLevel(32)
        row.strata = strata
    end
    S.watch(bar)
    wipe(row.order)
    wipe(row.seen)
    wipe(row.ph)
    local parts = row.parts
    wipe(parts)
    parts[1], parts[2], parts[3], parts[4], parts[5] = row.align, row.w, row.h, row.gap, generation
    row.split, row.before, row.span, row.hasTimer = first and first-1, 0, 0, false
    local slots = 0
    for i, item in ipairs(plan) do
        if first and i >= first and i <= last and (pending or item.ph or not item.hidden) then
            row.span = row.span + 1
            slots = slots + 1
        else
            local cell = addCell(row, item)
            if not cell then return false end
            parts[#parts+1] = cell.style .. (cell.fixed and "=" or "+")
            if item.ph then
                row.ph[#row.ph+1] = item.ph
                slots = slots + 1
                if first and i < first then row.before = row.before + 1 end
            end
        end
    end
    -- CDM drops masked live icons but retains placeholder slots. Verify
    -- its public layout width before using that slot count as an offset.
    if first then parts[#parts+1] = first .. ":" .. row.span end
    if first and not pending then
        local width = bar._acLiveW
        if secret(width) or type(width) ~= "number"
            or math.abs(width - (slots * row.step - row.gap)) > 0.01 then
            -- Releasing a mask changes the measured width. Bound retries
            -- just like a failed visibility confirmation to avoid a loop.
            fallback(row.key, "Could not confirm the native timer layout.", true)
            return false
        end
    end
    for id, cell in pairs(row.pool) do
        if not row.seen[id] then park(cell, true) end
    end
    local sig = table.concat(parts,"|")
    local hostile = S.enemy()
    if sig ~= row.signature or row.hostile ~= hostile then
        arrange(row,hostile)
        row.signature = sig
    end
    return true
end

local function markPacked(row)
    for _, cell in ipairs(row.order) do
        if cell.rule then
            cell.rule.packed = row.key
            cell.rule.status = "dynamic on " .. (row.bd.name or row.key)
                .. (cell.fixed and " (Always Show)" or "")
        end
    end
end

local function commit(row, keepCentre)
    -- Only touch placeholders allocated by EllesmereUI. The viewer handles
    -- its own icons using its built-in missing-state presentation.
    for _, ph in ipairs(row.ph) do
        S.hidePlaceholder(ph)
    end
    row.pending, row.active = nil, true
    if row.split or row.hasTimer then S.watchNativeTimers() end
    place(row, keepCentre)
    markPacked(row)
    S.trace("layout_commit")
    issues[row.key] = nil
end

local function hasViewerRule(icons)
    for _, icon in ipairs(icons) do
        local id = icon.cooldownID
        if valid(id) and S.entries[id] then return true end
    end
end

-- Changing a spell in the picker does not reset a different bar's retry limit.
function S.releaseBar(key)
    issues[key] = nil
    release(key)
end

function S.nativeOnly(key)
    return issues[key] and issues[key].native
end

-- Restore CDM after a failed settings override or fixed slot. release()
-- already queues another placement for a row that was masked.
function S.yieldBar(key)
    local masked = masks[key]
    release(key)
    S.say(S.barName(key) .. " - Tracking Paused. Using stock EUI CDM. See /sdb summary.", "warning")
    if not masked then ns.QueueReanchor() end
end

local function nextMask(row, first, last)
    if not first then return true end
    row.keep = row.keep or {}
    wipe(row.keep)
    for i=first,last do row.keep[plan[i].cd] = true end
    return row.keep
end

local function collectBar(key, icons, bd, bar, sd)
    local issue = issues[key]
    if issue then
        if issue.retry ~= "trying" then return "layout paused" end
        -- Combat may have started between the queued request and either
        -- of the two layout passes. Leave the recovery for combat end.
        if InCombatLockdown() then
            issue.retry = "waiting"
            S.afterCombat.Defer("layout", S.retryFlow)
            return "retry after combat"
        end
    end
    local why = reason(bd)
    if why then return why end
    local ready, reasonText, pending, custom, first, last = planner.describe(key, icons, sd, bd, masks[key])
    if not ready then return reasonText end
    local row = rows[key] or createRow(key)
    -- The timer can start or expire between the two CDM passes. Allow
    -- one confirmation of the new mask, never an open-ended retry.
    local previous = masks[key]
    local changedMode = (first ~= nil) ~= (type(previous) == "table")
    if pending and row.pending and (not changedMode or row.pending >= 2) then
        fallback(key, "EUI CDM did not confirm icon visibility.", true)
        return "layout paused"
    end
    local left, right
    if pending and row.active and not row.pending and (first or type(previous) == "table") then
        left, right = planner.currentRun()
    end
    local stable = row.active and row.x and row.bar == bar and row.bd == bd and not row.split
        and row.align == 0.5 and row.size == bd.iconSize and row.spacing == bd.spacing
    local hadTimer = row.hasTimer
    if not prepare(row, bd, bar, custom, left or first, right or last, pending and not left) then
        return "unresolved layout"
    end
    masks[key] = nextMask(row, first, last)
    if not pending or left then
        commit(row, stable and not row.split and row.align == 0.5 and hadTimer ~= row.hasTimer)
    else
        row.active = false
        row.root:SetAlpha(0)
        muteTail(row, false)
    end
    if pending then
        row.pending = (row.pending or 0) + 1
        ns.QueueReanchor()
    end
    row.touched = true
end

local function noteFallback(key, icons, why, sd)
    S.trace("layout_fallback")
    for _, icon in ipairs(icons) do
        local cd = icon.cooldownID
        local rule = valid(cd) and S.entries[cd]
        if rule then rule.note = " (" .. why .. ")" end
    end
    for sid, rec in pairs(S.custom) do
        if S.isCustomAura(sd, sid) then
            rec.status = "EUI CDM Default on " .. S.barName(key) .. " (" .. why .. ")"
        end
    end
end

local function collectCandidate(key, icons, bd, bar, customs, sd)
    if customs and not hasViewerRule(icons) then
        local found = false
        for sid in pairs(S.custom) do
            if S.isCustomAura(sd, sid) then found = true; break end
        end
        if not found then return end
    end
    local why = collectBar(key, icons, bd, bar, sd)
    if why then noteFallback(key, icons, why, sd) end
end

local emptyIcons = {}
function S.collectFlow()
    if S.fixed then return end
    for _, row in pairs(rows) do row.touched = nil end
    local customs = next(S.custom)
    -- With no native icons CDM may omit this bar from cdmBarIcons.
    for key in pairs(customs and ns.cdmBarFrames or ns.cdmBarIcons) do
        local icons = ns.cdmBarIcons[key] or emptyIcons
        local bd, bar = ns.barDataByKey[key], ns.cdmBarFrames[key]
        if bar and S.eligible(bd) and bd.barType == "buffs" and (customs or hasViewerRule(icons)) then
            -- Keep the same assignment for error reporting, even if building
            -- the row fails. Never retry a failed settings lookup here.
            local ok, sd = pcall(ns.GetBarSpellData, key)
            local why
            if ok then
                ok, why = pcall(collectCandidate, key, icons, bd, bar, customs, sd)
            else
                why, sd = sd, nil
            end
            planner.clear()
            if not ok then
                -- Building engine containers can allocate permanent frames.
                -- Never repeat a failed build automatically.
                fallback(key, why, false)
                -- Malformed settings may themselves have caused the error.
                pcall(noteFallback, key, icons, "layout paused", sd)
            end
        end
    end
    for key, row in pairs(rows) do
        if not row.touched and (masks[key] or #row.order > 0) then release(key) end
    end
    planner.clearPlacementInfo()
end

local function placeActive(row)
    local bd = row.bd
    if row.restyle or row.growth ~= bd.growDirection or row.size ~= bd.iconSize
        or row.spacing ~= bd.spacing or bd.verticalOrientation or (bd.numRows or 1) ~= 1
        or bd.hidePlaceholderIcon or bd.showInactiveBuffIcons then
        row.restyle = nil
        ns.QueueReanchor()
    end
    place(row)
end

-- Target tokens can change without an aura update. Refresh the painted
-- group and its centring guide together.
local function refresh(row, force, hostile)
    if row.hostile ~= hostile then
        arrange(row, hostile)
        S.schedule()
    elseif force and hostile then
        for _, cell in ipairs(row.order) do
            if cell.unit == "target" and cell.allowed then
                cell.draw.frame:UpdateAllAuras()
                if cell.guide and cell.guide.on then cell.guide.frame:UpdateAllAuras() end
            end
        end
    end
end

local function forActive(action, ...)
    for key, row in pairs(rows) do
        if row.active then
            local ok, err = pcall(action, row, ...)
            if not ok then fallback(key, err, true) end
        end
    end
end

function S.placeFlow()
    forActive(placeActive)
end
function S.refreshFlow(force, hostile)
    forActive(refresh, force, hostile)
    S.refreshGlows(force, hostile)
end
function S.bumpFlow()
    planner.clearPlacementInfo()
    generation = generation + 1
end

-- A parked cell can reuse its filters later. Mark it stale too, but only
-- request a layout when the change affects a cell currently in the row.
function S.invalidateFlowSpell(id)
    planner.clearPlacementInfo()
    local refresh = false
    for _, row in pairs(rows) do
        for _, cell in pairs(row.pool) do
            if cell.gen and cell.ids[id] then
                cell.gen = nil
                if cell.live then refresh = true end
            end
        end
    end
    return refresh
end

function S.restyleFlow(key)
    local row = rows[key]
    if not row or row.restyle then return end
    -- CDM sends this on unchanged passes too. Recheck the style on the
    -- next layout, keeping each cell's last applied signature for comparison.
    row.restyle = true
    S.schedule()
end
