if EUI_CLIENT_BLOCKED then return end
-- Single-row layout for the Forever cooldown viewer. Only the CDM bar's
-- public rectangle is measured. The engine lays out the aura groups and
-- positions the downstream cells, even while their contents are secret.
local _, S = ...
if S.failed then return end
local E, ns, AK, AC = EllesmereUI, S.ns, S.AK, S.AC
local valid, secret = S.valid, E.IsSecret
local rows, masks, issues = {}, {}, {}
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
        and ns._missingFlipBars and ns.CDMApplyVisibility) then return "CDM layout API unavailable" end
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
            candidateFilters={includeSpellIDs=cell.ids}, maxFrameCount=1,
            initializeFrame=guideInit, layout=layout,
        })
    else
        c:SetFrameLevel(row.root:GetFrameLevel()+5)
        AK.AddGroupToContainer(c, {
            key=groupKey, filter=filter, maxFrameCount=1,
            candidateFilters={includeSpellIDs=cell.ids}, layout=layout,
            style=cell.style, extraInit=S.initIcon,
        })
    end
    AK.FinishContainer(c, cell.unit)
    return {frame=c, sig=cell.sig, advance=advance, height=row.h, on=true}
end

local function syncGroup(g, cell, advance, height)
    local c = g.frame
    if g.sig ~= cell.sig then
        g.sig = nil
        c:SetAuraGroupCandidateFilters(groupKey, {includeSpellIDs=cell.ids})
        g.sig = cell.sig
    end
    if g.advance ~= advance or g.height ~= height then
        c:SetAuraGroupLayout(groupKey, {elementWidth=advance, elementHeight=height})
        g.advance, g.height = advance, height
    end
end

local function enable(g, on)
    if not g or g.on == on then return end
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

local function park(cell)
    S.parkGlows(cell)
    if not cell.live and not (cell.draw and cell.draw.on) then return end
    cell.live = false
    cell.rule = nil
    cell.draw.frame:SetAlpha(0)
    hideIdle(cell)
    enable(cell.draw, false)
    enable(cell.guide, false)
end

local function filters(cell, sid, display, info)
    if cell.gen == generation and cell.sid == sid and cell.display == display then return end
    cell.ids, cell.sig = S.filters(sid, display, info)
    cell.sid, cell.display, cell.gen = sid, display, generation
end

local function addCell(row, item)
    local rule, sid, ss = item.rule, item.sid, item.ss
    local mine = item.personal
    local unit = item.unit or "player"
    local id = item.token .. ":" .. unit .. (mine and ":own" or "")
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
    filters(cell, sid, item.display, item.info)
    local style, stamp = S.styleFor(bd, ss, row.key, row.w, row.h, cell.stamp, row)
    if style then
        AK.styles[cell.style] = style
        if cell.draw then AK.RestyleSoon(cell.style) end
        cell.stamp = stamp
    end
    cell.fixed, cell.rule = item.fixed, rule
    if not cell.draw then
        cell.draw = makeGroup(row, cell, row.step, false)
    else
        syncGroup(cell.draw, cell, row.step, row.h)
    end
    if row.align > 0 and not item.fixed then
        local delta = row.align * row.step
        if not cell.guide then cell.guide = makeGroup(row, cell, delta, true)
        else syncGroup(cell.guide, cell, delta, row.h) end
    end
    idleArt(row, cell, bd, ss)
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
    local origin, offset = root, row.align * row.gap
    for _, cell in ipairs(order) do
        local allowed = cell.unit ~= "target" or hostile
        cell.allowed = allowed
        enable(cell.draw, allowed)
        cell.draw.frame:SetAlpha(allowed and 1 or 0)
        if cell.fixed then offset = offset - row.align * row.step end
        if cell.guide then
            local use = row.align > 0 and not cell.fixed and allowed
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
    for _, cell in ipairs(order) do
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

local function place(row)
    local bar, bd, root = row.bar, row.bd, row.root
    local profile = ns.ECME.db and ns.ECME.db.profile
    if not row.active or not (profile and profile.cdmBars and profile.cdmBars.enabled)
        or ns.cdmBarFrames[row.key] ~= bar or ns.barDataByKey[row.key] ~= bd
        or not bd.enabled or bar._visHidden or not bar:IsVisible() then
        root:SetAlpha(0)
        return
    end
    local l, b, w, h, scale = S.proxyRect(bar, root, row.scale)
    if not l then root:SetAlpha(0); return end
    row.scale = scale
    local x = l + row.align * w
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
    local why = not secret(err) and type(err) == "string" and err or "layout unavailable"
    local issue = {message = "Fixed slots. " .. why}
    if transient and not issues[key] then
        issue.retry = "waiting"
        if InCombatLockdown() then S.afterCombat.Defer("layout", S.retryFlow) end
    end
    if not issues[key] then S.say(S.barName(key) .. " - " .. issue.message) end
    issues[key] = issue
    release(key)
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

local function describe(key, icons, sd)
    local shared, custom = false, false
    local pending = false
    local order = #icons > 0 and ns.cdmBarFrames[key]._cachedBuffOrder
    for _, icon in ipairs(icons) do
        local cd = icon.cooldownID
        local ph = icon._isPlaceholderFrame and S.owned(icon)
        if not valid(cd) or not (ph or (BuffIconCooldownViewer and icon.viewerFrame == BuffIconCooldownViewer)) then
            return nil, "mixed timers or non-aura icons"
        end
        local fc = ns._ecmeFC[icon]
        local rule = S.entries[cd]
        local info = S.info(cd)
        local display = publicSpell(icon, cd, info) or (rule and rule.sid)
        if not valid(display) then return nil, "unresolved viewer entry" end
        if S.needsNativeTimer(info, display) then return nil, "native self-debuff timer" end
        -- The viewer gives summon timers priority over auras. Check only for
        -- a public timer record, never its contents. hasAura alone is unreliable.
        if not ph then
            local timer = icon.totemData
            if not secret(timer) and type(timer) == "table" then return nil, "native summon timer" end
        end
        local unit = rule and rule.unit or S.personalUnit(info, display)
        if not unit then return nil, "personal friendly-target buff" end
        local sid = ph and display or S.viewerSettingsID(fc, display)
        local ss = S.resolve(icon,sid,sd,key)
        local mode = ss and ss.alwaysShow
        if mode == "missing" then return nil, "Show When Missing" end
        if fc and (fc._cdStateShiftHidden or fc._cdStateHidden) then return nil, "conditional visibility" end
        if not ph and not (fc and fc._missingActiveHidden) then pending = true end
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
        if rule then item.sid = rule.sid end
        item.info, item.personal, item.unit = info, not rule, unit
        item.rule, item.fixed, item.ph = rule, fixed, ph and icon
    end
    -- CDM draws zero-duration custom buffs in an independent tail. Bring
    -- those same IDs into this row, leaving timed presets on the v2 path.
    if sd and sd.customSpellIDs and sd.assignedSpells then
        -- CDM may never build a viewer order for a custom-only bar.
        if #icons == 0 and key == "buffs" and sd.buffDisplayOrder then
            order = {}
            for i, token in ipairs(sd.buffDisplayOrder) do order[token] = i end
        end
        for _, sid in ipairs(sd.assignedSpells) do
            if valid(sid) and sd.customSpellIDs[sid] then
                if sd.spellDurations and (sd.spellDurations[sid] or 0) > 0 then
                    return nil, "cast timer"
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
                    shared = true
                end
                custom = true
            end
        end
    end
    if not shared then return nil, "Always Show" end
    return true, nil, pending, custom
end

local function prepare(row, bd, bar, custom)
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
    for _, item in ipairs(plan) do
        local cell = addCell(row, item)
        if not cell then return false end
        parts[#parts+1] = cell.style .. (cell.fixed and "=" or "+")
        if item.ph then row.ph[#row.ph+1] = item.ph end
    end
    for id, cell in pairs(row.pool) do
        if not row.seen[id] then park(cell) end
    end
    local sig = table.concat(parts,"|")
    local hostile = S.enemy()
    if sig ~= row.signature or row.hostile ~= hostile then
        arrange(row,hostile)
        row.signature = sig
    end
    return true
end

local function commit(row)
    -- Only touch placeholders allocated by EllesmereUI. The viewer handles
    -- its own icons using its built-in missing-state presentation.
    for _, ph in ipairs(row.ph) do
        S.hidePlaceholder(ph)
    end
    row.pending, row.active = nil, true
    place(row)
    for _, cell in ipairs(row.order) do
        if cell.rule then
            cell.rule.packed = row.key
            cell.rule.status = "dynamic on " .. (row.bd.name or row.key)
                .. (cell.fixed and " (Always Show)" or "")
        end
    end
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
    S.say(S.barName(key) .. " - Sharing paused. Using stock CDM. See /cdmdebuffs.")
    if not masked then ns.QueueReanchor() end
end

-- Build the complete replacement before asking CDM to hide anything.
-- On the confirmation pass CDM must have hidden every native icon.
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
    local ready, reasonText, pending, custom = describe(key, icons, sd)
    if not ready then return reasonText end
    local row = rows[key] or createRow(key)
    if pending and row.pending then
        fallback(key, "CDM did not confirm icon visibility.", true)
        return "layout paused"
    end
    if not prepare(row, bd, bar, custom) then return "unresolved layout" end
    masks[key] = true
    if pending then
        row.pending, row.active = true, false
        row.root:SetAlpha(0)
        muteTail(row, false)
        ns.QueueReanchor()
    else
        commit(row)
    end
    row.touched = true
end

local function noteFallback(key, icons, why, sd)
    for _, icon in ipairs(icons) do
        local cd = icon.cooldownID
        local rule = valid(cd) and S.entries[cd]
        if rule then rule.note = " (" .. why .. ")" end
    end
    for sid, rec in pairs(S.custom) do
        if S.isCustomAura(sd, sid) then
            rec.status = "CDM default on " .. S.barName(key) .. " (" .. why .. ")"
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
            clearPlan()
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
function S.bumpFlow() generation = generation + 1 end

-- A parked cell can reuse its filters later. Mark it stale too, but only
-- request a layout when the change affects a cell currently in the row.
function S.invalidateFlowSpell(id)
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
