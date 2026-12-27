if EUI_CLIENT_BLOCKED then return end
-- Only a positive choice creates a rule.
local name, S = ...
local E = EllesmereUI
local module = "EllesmereUICooldownManager"
local ns = E and E._ModuleNS and E._ModuleNS[module]
local I = ns and ns._hookInternals
local AC = type(I) == "table" and rawget(I, "_AC")
local AK = E and E.AuraKit
local version = C_AddOns.GetAddOnMetadata(name, "Version") or "?"
local cdmVersion = C_AddOns.GetAddOnMetadata(module, "Version") or "?"
local function say(msg)
    print("|cff0cd29fShared Debuffs|r " .. msg)
end
S.say = say
-- Optional detailed capture. Only pass constant decision names.
function S.trace(decision)
    local sink = SharedDebuffsDiagnosticEvent
    if type(sink) == "function" then pcall(sink, decision) end
end
-- Keep one session-only diagnostic. Never format a secret error or let
-- control sequences from a dependency become clickable chat markup.
function S.recordError(where, err)
    S.trace("handled_error")
    if not E.IsSecret(err) and type(err) == "string" then
        S.lastError = where .. " - " .. err:sub(1, 200):gsub("[%c|]", " ")
    end
end
function S.barName(key)
    local bd = ns.barDataByKey[key]
    return bd and bd.name or key
end
S.entries = {}
-- Viewer cooldown IDs are numeric. Custom spell choices use the same
-- "s" + spell ID convention as CDM's buff display order.
S.custom = {}
S.cooldownIcons = {}
S.cooldownStatus = {}
S.menu = "Open EllesmereUI options to load the picker."
local db
local function report(arg)
    arg = (arg or ""):lower():match("^%s*(.-)%s*$")
    if S.ready and not S.failed and S.barCommand(arg) then return end
    if (arg == "fixed" or arg == "auto") and S.ready and not S.failed then
        if InCombatLockdown() then say("Change layout out of combat."); return end
        S.fixed = arg == "fixed"
        db.layout = S.fixed and "fixed" or nil
        if S.fixed then S.stopFlow() else wipe(S.flowIssues) end
        S.syncTracking()
        ns.QueueReanchor()
        say(S.fixed and "Fixed slots (v2 layout). Your spell choices are unchanged."
            or "Automatic layout. Your spell choices are unchanged.")
        return
    end
    if arg == "reset" and S.ready and not S.failed then
        if InCombatLockdown() then say("Reset is available out of combat."); return end
        S.reset()
        say("Sharing off for every icon on this character.")
        return
    end
    say(version .. "  /  CDM " .. cdmVersion .. "  /  " .. (S.failed or S.menu))
    if S.glowWarning then say(S.glowWarning) end
    if S.barMenuWarning then say(S.barMenuWarning) end
    if S.lastError then say("Last error this session: " .. S.lastError) end
    if S.failed or not S.ready then return end
    say("Tracking Bars: /cdmdebuffs bars lists choices and status.")
    say(S.fixed and "Fixed slots. /cdmdebuffs auto to enable compact rows."
        or "Automatic layout. /cdmdebuffs fixed restores v2 spacing.")
    local last = S.lastLayoutBlocker
    if last then
        local label = C_Spell.GetSpellName(last.id)
        local spell = "ID " .. last.id
        if not E.IsSecret(label) and type(label) == "string" and label ~= "" then
            spell = label .. " (" .. spell .. ")"
        end
        say("Last spell to block automatic layout on " .. last.bar .. " - " .. spell .. ", " .. last.reason .. ".")
    end
    for key, issue in pairs(S.flowIssues) do
        local retry = issue.retry == "waiting" and "One retry pending out of combat."
            or issue.retry == "trying" and "Waiting for an eligible layout." or "Use /cdmdebuffs auto to retry."
        say(S.barName(key) .. " - " .. issue.message .. " " .. retry)
    end
    if not next(S.entries) and not next(S.cooldownIcons) then
        say("Icon sharing off. Right-click a tracked buff icon and choose Track Aura From.")
    end
    for cd, rec in pairs(S.entries) do
        local label = C_Spell.GetSpellName(rec.sid) or tostring(rec.sid)
        local source = rec.custom and ("custom " .. rec.sid) or ("CDM " .. cd)
        local mode = rec.equivalent and (rec.conflict and "target, equivalent already on this bar"
            or "target + equivalents") or rec.unit
        say(label .. " (" .. mode .. ", " .. source .. ") - " .. (rec.status or "waiting for layout"))
    end
    for cd, selection in pairs(S.cooldownIcons) do
        local rule = S.cooldownRule(selection)
        if S.valid(cd) and rule then
            local label = C_Spell.GetSpellName(rule.spell)
            if E.IsSecret(label) or type(label) ~= "string" or label == "" then label = tostring(rule.spell) end
            local mode = rule.equivalent and " + equivalents" or ""
            say(label .. mode .. " (cooldown, CDM " .. cd .. ") - " .. (S.cooldownStatus[rule] or "waiting for layout"))
        end
    end
end
SLASH_SHAREDDEBUFFSCDM1 = "/cdmdebuffs"
SlashCmdList.SHAREDDEBUFFSCDM = report
local function supports(t, ...)
    if type(t) ~= "table" then return false end
    for i = 1, select("#", ...) do
        if type(t[select(i, ...)]) ~= "function" then return false end
    end
    return true
end
if not E or E.IS_FOREVER ~= true or E.IS_122 then
    S.failed = "Requires WoW Forever and a supported EllesmereUI."
    return
end
if C_AddOns.IsAddOnLoaded("EllesmereUI_SharedDebuffs") then
    S.failed = "Disable the old EllesmereUI_SharedDebuffs companion and reload."
    say(S.failed)
    return
end
local rankOf = S.rankOf
if type(rankOf) ~= "table" then
    S.failed = "Missing rank data. Replace the entire SharedDebuffsCDM folder and reload."
    say(S.failed)
    return
end
if not supports(ns, "ResolveSpellSettings", "CDM_AuraIconsPlaced", "CDM_KeptAuraPoke",
        "CDM_AuraIconsRestyle", "GetBarSpellData", "EffectiveBarAlpha", "QueueReanchor",
        "CdmBlizzIcons", "CdmClassicIcons")
    or not supports(AC, "BuildStyle", "InitExtra", "ApplyExtra", "StyleSig")
    or not supports(AK, "CreateContainer", "RestyleSoon")
    or not AK.styles or not supports(E, "IsSecret", "NewCombatQueue", "GetFontPath") or rawget(I, "broken")
    or not ns.barDataByKey or not ns.cdmBarFrames or not ns.cdmBarIcons or not ns._ecmeFC
    or type(ns._placeholderFrames) ~= "table" or not ns.ECME then
    S.failed = "Inactive. CDM or AuraKit integration changed. Tested offline with CDM 10.2.3."
    say(S.failed)
    return
end
S.ns, S.AC, S.AK = ns, AC, AK
local secret = E.IsSecret
local function valid(id)
    return not secret(id) and type(id) == "number" and id > 0 and id % 1 == 0
end
S.valid = valid
function S.eligible(bd)
    return bd and bd.enabled and not bd.isGhostBar and bd.key ~= ns.FOCUSKICK_BAR_KEY
        and (bd.barType == "buffs" or bd.barType == "cooldowns" or bd.barType == "utility")
end

-- Keep the original five-rank filter isolated
-- from linked abilities, matching EUI_Nameplates_AuraContainers.
local exactRanks = rankOf[7386]
-- Bind once per spell family. A cooldown's linked spells can include other
-- effects, so only use the reviewed rank list for Any Caster.
local cooldownByRank = {}
local function registerCooldown(spell, style, requireTarget, ranks)
    local rule = {spell=spell, style=style, ids={}, requireTarget=requireTarget}
    for _, rank in ipairs(ranks or rankOf[spell] or {spell}) do
        rule.ids[rank] = true
        cooldownByRank[rank] = rule
    end
    return rule
end
registerCooldown(7386, "sunder")
registerCooldown(770, "faerieFire", true)
registerCooldown(8647, "exposeArmor", true)
registerCooldown(120, "coneOfCold", true)
registerCooldown(122, "frostNova", true)
registerCooldown(853, "hammerOfJustice", true)
registerCooldown(20066, "repentance", true)
registerCooldown(2878, "turnUndead", true)
-- Scare Beast is absent from RankData. Use only the three ranks on viewer 200532.
registerCooldown(1513, "scareBeast", true, {1513, 14326, 14327})
registerCooldown(12809, "concussionBlow", true)
registerCooldown(1776, "gouge", true)
registerCooldown(5116, "concussiveShot", true)
registerCooldown(8056, "frostShock", true)
registerCooldown(5211, "bash", true)

-- Only Disarm and Riposte can opt into the experimental disarm group.
-- Hunter effects do not claim their own cooldown slots.
local disarmIDs = {
    [676]=true, [14251]=true, [409495]=true, -- Disarm, Riposte, Chimera Shot - Scorpid
    [1265054]=true, [1265055]=true, [1265056]=true, [1265057]=true, [1265058]=true, -- Mine!
}
local disarms, sharedDisarms = {}, {}
for sid, style in pairs({[676]="disarm", [14251]="riposte"}) do
    disarms[sid] = registerCooldown(sid, style, sid == 14251)
    sharedDisarms[sid] = {spell=sid, style=style .. "Equivalents", equivalent=true, ids=disarmIDs}
end
function S.cooldownSpell(sid)
    local rule = valid(sid) and cooldownByRank[sid]
    if rule then return rule.spell end
end
function S.cooldownEquivalents(sid)
    return valid(sid) and sharedDisarms[sid] or nil
end
-- Ordinary choices keep the original numeric spell ID in SavedVariables.
function S.cooldownRule(selection)
    if secret(selection) then return end
    if type(selection) == "table" then
        if not secret(selection.equivalent) and selection.equivalent == true then
            return S.cooldownEquivalents(selection.sid)
        end
    elseif valid(selection) then
        return cooldownByRank[selection]
    end
end
-- See docs/DEBUFF_INTERACTIONS.md for replacement evidence and trials.
-- Index configured spells separately from the harmful auras they produce.
-- In particular, a channel on the player is never an enemy debuff.
local bySpell = {}
local function family(spell, auras, allowedRanks)
    local ranks = allowedRanks or rankOf[spell] or {spell}
    local member = {id=auras and auras[1] or spell, ids={}}
    for _, id in ipairs(ranks) do bySpell[id] = member end
    for _, id in ipairs(auras or ranks) do
        member.ids[id], bySpell[id] = true, member
    end
    return member
end
local function pair(a, b)
    local ids = {}
    for id in pairs(a.ids) do ids[id] = true end
    for id in pairs(b.ids) do ids[id] = true end
    a.partner, b.partner = b, a
    a.candidates, b.candidates = ids, ids
    a.signature, b.signature = "pair:" .. a.id, "pair:" .. b.id
end
pair(family(7386), family(8647))
pair(family(6343), family(16914, {1278965, 1278968, 1278759}))
pair(family(116), family(120)) -- Frostbolt / Cone of Cold
-- Only Hamstring rank 3 matches Piercing Howl's 50% slow.
pair(family(7373, nil, {7373}), family(12323))
for sid, rule in pairs(disarms) do
    bySpell[sid] = {id=sid, ids=rule.ids, candidates=disarmIDs, signature="disarms:" .. sid}
end

function S.pairMember(sid)
    return valid(sid) and bySpell[sid] or nil
end
function S.equivalent(sid)
    local member = S.pairMember(sid)
    return member and member.partner and member.partner.id or nil
end
function S.pairConflict(sid, other)
    local member = S.pairMember(sid)
    if not member or not valid(other) then return false end
    if not member.partner then return member.candidates[other] and not member.ids[other] end
    -- An ordinary lower-rank Hamstring slot still covers rank 3.
    local ranks = rankOf[member.partner.id]
    return bySpell[other] == member.partner or (ranks ~= nil and rankOf[other] == ranks)
end
function S.equivalentHint(sid)
    if valid(sid) and sid == 676 then
        return "Experimental. Also tracks Riposte, Chimera Shot - Scorpid and the bird of prey's Mine! on your enemy."
    elseif valid(sid) and sid == 14251 then
        return "Experimental. Also tracks warrior Disarm, Chimera Shot - Scorpid and the bird of prey's Mine! on your enemy."
    end
    local id = S.equivalent(sid)
    local partner = id and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    if not secret(partner) and type(partner) == "string" and partner ~= "" then
        return "Any Caster + Equivalents also tracks " .. partner .. " on your enemy."
    end
end

-- EUI_CDM_ForeverLinkedAura handles these harmful effects on the player.
-- The normal player buff filter cannot reproduce their timers.
-- Full swipe lengths from CDM 10.2.3. CDM supplies the actual time left,
-- including recasts where the reported duration is only the remainder.
local nativeTimers = {[12328]=30, [1329555]=8, [400574]=18}
function S.nativeTimerLength(info, display)
    return nativeTimers[display] or (info and (
        (valid(info.spellID) and nativeTimers[info.spellID]) or
        (valid(info.overrideSpellID) and nativeTimers[info.overrideSpellID])))
end
function S.needsNativeTimer(info, display)
    return not not S.nativeTimerLength(info, display)
end

-- An inactive personal buff can have no placeholder. Use the same viewer
-- membership and routing as CDM. Display order can retain removed IDs.
local function viewerPartner(rule, key)
    local pool = BuffIconCooldownViewer and BuffIconCooldownViewer.itemFramePool
    if not (pool and pool.EnumerateActive and I.IsFrameIncluded and I.CategorizeFrame) then return end
    for frame in pool:EnumerateActive() do
        local cd = frame.cooldownID
        if valid(cd) and cd ~= rule.cd then
            local included = I.IsFrameIncluded(frame)
            if not secret(included) and included then
                local route, display, base = I.CategorizeFrame(frame, "buffs")
                if not secret(route) and route == key
                    and (S.pairConflict(rule.sid, display) or S.pairConflict(rule.sid, base)) then
                    return true
                end
            end
        end
    end
end

-- A separate icon on this row takes precedence over inferred coverage.
-- Check public configuration as well as the current set of viewer frames.
function S.iconPair(rule, key, sd)
    if not rule or not rule.equivalent then return end
    local member = bySpell[rule.sid]
    rule.conflict = nil
    if sd and sd.assignedSpells then
        for _, id in ipairs(sd.assignedSpells) do
            if S.pairConflict(rule.sid, id) then rule.conflict = true; return end
        end
    end
    local icons = ns.cdmBarIcons[key]
    if icons then
        for _, icon in ipairs(icons) do
            local cd = icon.cooldownID
            if valid(cd) and cd ~= rule.cd then
                local fc = ns._ecmeFC[icon]
                local id = icon._phSpellID
                if not valid(id) then id = fc and fc.spellID end
                if not valid(id) then
                    local info = S.info(cd)
                    id = info and info.spellID
                end
                if S.pairConflict(rule.sid, id) then rule.conflict = true; return end
            end
        end
    end
    if key == "buffs" and viewerPartner(rule, key) then rule.conflict = true; return end
    return member
end

-- Separate display candidates from the spell's identity. Explicit spell
-- glows, placeholder ownership and picker matching must stay on one family.
function S.iconFilters(owner, member, sid, display, info)
    owner.member = member
    if member then
        owner.ids, owner.sig = member.ids, "own:" .. member.id
        owner.candidates, owner.candidateSig = member.candidates, member.signature
    else
        owner.ids, owner.sig = S.filters(sid, display, info)
        owner.candidates, owner.candidateSig = owner.ids, owner.sig
    end
end

-- Compare two known public IDs using CDM's localized name and icon key.
-- Either ID can be missing from the enumerated ranks at first placement.
function S.sameRankFamily(a, b)
    if a == b then return true end
    local aRanks, bRanks = rankOf[a], rankOf[b]
    if aRanks and bRanks then return aRanks == bRanks end
    -- Apply the strict family's membership to inferred picker and slot matches.
    if exactRanks and (aRanks == exactRanks or bRanks == exactRanks) then return false end
    if ns.CDMRankName then
        local key = ns.CDMRankName(a)
        return key and key == ns.CDMRankName(b)
    end
    local family = ns.CDMRankFamily and ns.CDMRankFamily(a)
    return family and family.forms and family.forms[b]
end

-- One classification for the picker and personal icons on a shared row.
-- An unknown unit leaves the picker free to offer both choices.
function S.unitOf(info, sid)
    -- A raid-wide buff also lands on the caster. CDM can mark it as
    -- non-self even though the icon should follow the player's copy.
    local ranks = rankOf[sid]
    if ranks and ranks.raidBuff then return "player" end
    if info and not secret(info.selfAura) and type(info.selfAura) == "boolean" then
        return info.selfAura and "player" or "target"
    end
    if ranks and ranks.enemy then return "target" end
    if C_Spell.IsSpellHarmful then
        local harmful = C_Spell.IsSpellHarmful(sid)
        if not secret(harmful) and harmful then return "target" end
    end
end

-- A personal target group can only follow harmful auras on enemies.
-- Leave friendly-target spells (including dual-purpose spells) with CDM.
-- Known target ranks already describe the debuff, even for AoE casts.
function S.personalUnit(info, sid)
    local unit = S.unitOf(info, sid) or "player"
    if unit == "target" and not (rankOf[sid] and rankOf[sid].enemy) and C_Spell.IsSpellHelpful then
        local helpful = C_Spell.IsSpellHelpful(sid)
        if not secret(helpful) and helpful then return nil end
    end
    return unit
end

function S.info(cd)
    local get = C_CooldownViewer and C_CooldownViewer.GetCooldownViewerCooldownInfo
    if get and valid(cd) then
        local ok, info = pcall(get, cd)
        if ok and type(info) == "table" and not secret(info) then return info end
    end
end

function S.cooldownIconEligible(cd, sid, key)
    local rule = valid(sid) and cooldownByRank[sid]
    if not valid(cd) or not rule or secret(key) or type(key) ~= "string" then return false end
    local bd = ns.barDataByKey[key]
    if not S.eligible(bd) or (bd.barType ~= "cooldowns" and bd.barType ~= "utility") then return false end
    local info = S.info(cd)
    if not info or S.cooldownSpell(info.spellID) ~= rule.spell then return false end
    -- Offline predictions cannot establish live aura metadata. Keep the
    -- observed Sunder and Disarm behavior on clients with incomplete data.
    if rule.requireTarget then
        if secret(info.hasAura) or info.hasAura ~= true
            or secret(info.selfAura) or info.selfAura ~= false then return false end
        local category = info.category
        if secret(category) or (category ~= nil and category ~= 0 and category ~= 1) then return false end
    end
    local flags = info.flags
    if secret(flags) then return false end
    if flags ~= nil and flags ~= 0 then
        local hideAura = Enum and Enum.CooldownSetSpellFlags and Enum.CooldownSetSpellFlags.HideAura
        if not valid(flags) or not valid(hideAura) or not bit or not bit.band or bit.band(flags, hideAura) ~= 0 then
            return false
        end
    end
    local ok, data = pcall(ns.GetBarSpellData, key)
    if not ok or secret(data) or type(data) ~= "table" then return false end
    -- CDM treats unmarked legacy hosted buffs as the plain slot.
    if data.hostedBuffSpellIDs and data.hostedBuffSpellIDs[sid]
        and not (ns.ListHasHostedMarker and data.assignedSpells
            and ns.ListHasHostedMarker(data.assignedSpells, sid)) then return false end
    return not ((data.customSpellIDs and data.customSpellIDs[sid])
        or (data.customSpellDurations and data.customSpellDurations[sid])
        or (data.customSpellGroups and data.customSpellGroups[sid])
        or (data.spellDurations and (data.spellDurations[sid] or 0) > 0))
end

-- Combine public CDM data and the generated ranks. Only expand IDs
-- supplied directly by the viewer, never a chain of inferred links.
local function expand(ids, id)
    if ns.CdmAddAuraID then ns.CdmAddAuraID(ids, id) end
    local ranks = rankOf[id]
    local family = ns.CDMRankFamily and ns.CDMRankFamily(id)
    if family and family.forms then
        -- Two effects can share a name and icon. Preserve explicit viewer
        -- links, but do not infer a link between distinct known effects.
        for rank in pairs(family.forms) do
            if valid(rank) and (not ranks or not rankOf[rank] or rankOf[rank] == ranks) then
                ids[rank] = true
            end
        end
    end
    if ranks and ranks ~= exactRanks then
        for _, rank in ipairs(ranks) do ids[rank] = true end
    end
end

local function viewerIDs(info, add)
    if not info then return end
    add(info.spellID)
    add(info.overrideSpellID)
    add(info.overrideTooltipSpellID)
    local linked = info.linkedSpellIDs
    if not secret(linked) and type(linked) == "table" then
        for i = 1, #linked do add(linked[i]) end
    end
end

function S.filters(sid, display, info, canonical, claimed)
    local ids = {}
    -- Only the selected spell can constrain the filter. A secondary
    -- link from a different entry must never replace the selection.
    local ranks = valid(sid) and rankOf[sid]
    if ranks and ranks == exactRanks then
        for _, rank in ipairs(ranks) do ids[rank] = true end
        return ids, table.concat(ranks, ",")
    end
    local seeds = {}
    local function add(id)
        if valid(id) and not ids[id] then
            ids[id] = true
            seeds[#seeds+1] = id
        end
    end
    add(sid)
    add(display)
    if claimed then
        -- Tracking Bars share a viewer entry across variants. Match CDM's
        -- explicit links and base/override IDs without claiming a neighbour's
        -- configured spell or deriving another rank family from a link.
        local extra = {}
        local function link(id)
            if not valid(id) or claimed[id] then return end
            extra[id] = true
            if ns.CdmAddAuraID then ns.CdmAddAuraID(extra, id) end
        end
        link(canonical)
        viewerIDs(info, link)
        for id in pairs(extra) do
            if not claimed[id] then ids[id] = true end
        end
    else
        viewerIDs(info, add)
    end
    for _, id in ipairs(seeds) do expand(ids, id) end
    local sorted = {}
    for id in pairs(ids) do sorted[#sorted + 1] = id end
    table.sort(sorted)
    assert(#sorted > 0, "No aura IDs")
    return ids, table.concat(sorted, ",")
end

-- A custom tag alone can outlive its slot. Check the current assignment
-- before offering a choice and again when saving it.
function S.isCustomAura(data, sid)
    if not (data and data.customSpellIDs and data.customSpellIDs[sid] and data.assignedSpells)
        or (data.spellDurations and (data.spellDurations[sid] or 0) > 0) then return end
    for _, id in ipairs(data.assignedSpells) do
        if id == sid then return true end
    end
end

local function deactivate(cd)
    local rec = S.entries[cd]
    if rec and rec.detach then rec.detach() end
    if rec and rec.custom then S.custom[rec.sid] = nil end
    S.entries[cd] = nil
end
local function enable(cd, sid, unit, equivalent)
    local rec = {cd=cd, sid=sid, unit=unit, custom=type(cd)=="string",
        equivalent=equivalent == true and unit == "target" and bySpell[sid] ~= nil or nil}
    S.entries[cd] = rec
    if rec.custom then S.custom[sid] = rec end
end
-- A pre-1.1.1 timer choice stays removable without entering the layout.
function S.savedIcon(cd)
    return db[cd]
end
function S.choose(cd, sid, unit, key)
    if not S.ready or S.failed or not key or not valid(sid) then return end
    local blocked = S.barEditBlock()
    if blocked then say(blocked); return end
    if not valid(cd) then
        local bd = ns.barDataByKey[key]
        if secret(cd) or type(cd) ~= "string" or cd ~= "s" .. sid
            or not S.eligible(bd) or bd.barType ~= "buffs" then return end
        local ok, data = pcall(ns.GetBarSpellData, key)
        if not ok or not S.isCustomAura(data, sid) then return end
    end
    if unit and S.needsNativeTimer(S.info(cd), sid) then return end
    local paired = unit == "equivalent" or nil
    if paired then
        if not bySpell[sid] then return end
        unit = "target"
    end
    if unit ~= nil and unit ~= "player" and unit ~= "target" then return end
    deactivate(cd)
    db[cd] = nil
    if unit then
        db[cd] = {sid=sid, unit=unit, equivalent=paired}
        enable(cd, sid, unit, paired)
        if S.fixed and S.entries[cd].custom then
            say("Choice saved. Custom aura sharing needs automatic layout. Use /cdmdebuffs auto to enable it.")
        end
    end
    if next(S.entries) then S.releaseBar(key) else S.stopFlow() end
    S.syncTracking()
    ns.QueueReanchor()
end
function S.chooseCooldown(cd, sid, enabled, key, equivalent)
    if not S.ready or S.failed or secret(enabled) or type(enabled) ~= "boolean" then return end
    local blocked = S.barEditBlock()
    if blocked then say(blocked); return end
    if not S.cooldownIconEligible(cd, sid, key) then return end
    if secret(equivalent) or (equivalent and (equivalent ~= true or not S.cooldownEquivalents(sid))) then return end
    local selection = equivalent and {sid=sid, equivalent=true} or sid
    S.cooldownIcons[cd] = enabled and selection or nil
    db.cooldownIcons = next(S.cooldownIcons) and S.cooldownIcons or nil
    S.syncTracking()
    ns.QueueReanchor()
end
function S.reset()
    if S.stopFlow then S.stopFlow() end
    S.fixed = false
    for cd in pairs(S.entries) do deactivate(cd) end
    wipe(S.cooldownIcons)
    local bars = db.bars
    wipe(db)
    db.bars = bars
    S.syncTracking()
    ns.QueueReanchor()
end
local load = CreateFrame("Frame")
load:RegisterEvent("ADDON_LOADED")
load:SetScript("OnEvent", function(self, _, addon)
    if addon ~= name then return end
    self:UnregisterAllEvents()
    if not (S.syncTracking and S.afterCombat and S.retryFlow and S.invalidateFlowSpell and S.installMenu
        and S.trackGlows and S.initBars and S.barCommand and S.refreshBars and S.makeBarArt) then
        S.failed = "Incomplete installation. Replace the entire SharedDebuffsCDM folder and reload."
        say(S.failed)
        return
    end
    if type(SharedDebuffsCDMDB) ~= "table" then SharedDebuffsCDMDB = {} end
    db = SharedDebuffsCDMDB
    S.fixed = db.layout == "fixed"
    local cooldowns = db.cooldownIcons
    if not secret(cooldowns) and type(cooldowns) == "table" then
        for cd, selection in pairs(cooldowns) do
            if valid(cd) and S.cooldownRule(selection) then S.cooldownIcons[cd] = selection end
        end
    end
    db.cooldownIcons = next(S.cooldownIcons) and S.cooldownIcons or nil
    for cd, rule in pairs(db) do
        if type(rule) == "table" and valid(rule.sid) and (valid(cd) or cd == "s" .. rule.sid)
            and (rule.unit == "player" or rule.unit == "target")
            and not S.needsNativeTimer(S.info(cd), rule.sid) then
            enable(cd, rule.sid, rule.unit, rule.equivalent)
        end
    end
    S.ready = true
    S.initBars(db)
    if S.hasBarChoices() then S.refreshBars() end
    S.syncTracking()
    S.installMenu()
end)
