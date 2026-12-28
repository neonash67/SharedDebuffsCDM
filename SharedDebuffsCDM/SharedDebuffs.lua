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
local say = S.say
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
        say(S.lastError, "error")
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
S.timerPriorities, S.stackIcons = {}, {}
S.menu = "Open EllesmereUI options to load the picker."
local db
local function command(arg)
    if arg == "" then return "messages" end
    if arg == "summary" or arg == "overview" then return "overview" end
    if arg == "bars" or arg == "cooldowns" or arg == "buffs" or arg == "messages" then return arg end
    if S.failed or not S.ready then return "overview" end
    if S.barCommand(arg) then return end
    if arg == "fixed" or arg == "auto" or arg == "reset" then
        local blocked = S.barEditBlock()
        if blocked then say(blocked, "warning"); return end
    end
    if arg == "fixed" or arg == "auto" then
        S.fixed = arg == "fixed"
        db.layout = S.fixed and "fixed" or nil
        if S.fixed then S.stopFlow() else wipe(S.flowIssues) end
        S.syncTracking()
        ns.QueueReanchor()
        say(S.fixed and "Fixed Layout. Your spell choices are unchanged."
            or "Automatic Layout. Your spell choices are unchanged.", "accent")
        return
    end
    if arg == "reset" then
        S.reset()
        say("Sharing off for every icon on this character.", "accent")
        return
    end
    say("Unknown command. Type /sdb help for the full command list.", "error")
end

-- Keep detailed placement states intact for diagnostics. Translate them only in player reports.
local function trackingStatus(status)
    if not status then return "Waiting for Layout" end
    if status:find("^dynamic on ") then return (status:gsub("^dynamic on ", "Tracking Active - Automatic Layout on ")) end
    if status:find("^fixed on ") then return (status:gsub("^fixed on ", "Tracking Active - Fixed Layout on ")) end
    if status:find("^shared slot ready on ") then return (status:gsub("^shared slot ready on ", "Tracking Active - Fixed Layout on ")) end
    if status:find("^timer ready on ") or status:find("^stacks ready on ") then
        return "Tracking Active " .. status:match("(on .*)")
    end
    if status:find("^timer unavailable") then return (status:gsub("^timer unavailable", "Unavailable")) end
    return status
end

function S.reportStatus(tab, say)
    if tab == "bars" and S.ready and not S.failed then
        S.barCommand("bars", say)
        return
    end
    if tab == "overview" or S.failed or not S.ready then
        say(version .. "  /  EUI CDM " .. cdmVersion .. "  /  " .. (S.failed or S.menu), S.failed and "error" or "accent")
        if S.glowWarning then say(S.glowWarning, "warning") end
        if S.barMenuWarning then say(S.barMenuWarning, "warning") end
        if S.lastError then say("Last error this session: " .. S.lastError, "error") end
        if S.failed or not S.ready then return end
        say("Use /sdb bars to view Tracking Bar choices and status.")
        say(S.fixed and "Fixed Layout. /sdb auto enables Automatic Layout."
            or "Automatic Layout. /sdb fixed enables Fixed Layout.")
        local last = S.lastLayoutBlocker
        if last then
            local label = C_Spell.GetSpellName(last.id)
            local spell = "ID " .. last.id
            if not E.IsSecret(label) and type(label) == "string" and label ~= "" then
                spell = label .. " (" .. spell .. ")"
            end
            say("Last spell to block Automatic Layout on " .. last.bar .. " - " .. spell .. ", " .. last.reason .. ".", "warning")
        end
        for key, issue in pairs(S.flowIssues) do
            local retry = issue.retry == "waiting" and "One retry pending out of combat."
                or issue.retry == "trying" and "Waiting for an eligible layout." or "Use /sdb auto to retry."
            say(S.barName(key) .. " - " .. issue.message .. " " .. retry, "warning")
        end
        if not next(S.entries) and not next(S.cooldownIcons) and not next(S.stackIcons) then
            say("Icon sharing off. Right-click a tracked buff icon and choose Shared Debuffs.")
        end
    end
    if tab ~= "cooldowns" then
        if tab == "buffs" and not next(S.entries) then say("Choose Shared Debuffs on a Buff icon to enable sharing.") end
        for cd, rec in pairs(S.entries) do
            local label = C_Spell.GetSpellName(rec.sid)
            if E.IsSecret(label) or type(label) ~= "string" or label == "" then label = tostring(rec.sid) end
            local source = rec.custom and ("Custom Spell " .. rec.sid) or ("Blizzard CDM ID " .. cd)
            local member = rec.equivalent and S.pairMember(rec.sid)
            local mode = S.barSourceLabels[rec.unit] or "Any Caster"
            if member then
                mode = rec.conflict and (mode .. ", conflicting effect on this bar") or S.groupLabel(rec.sid)
            end
            say(label .. " (" .. mode .. ", " .. source .. ") - " .. trackingStatus(rec.status),
                rec.conflict and "warning" or nil)
        end
    end
    if tab == "buffs" then return end
    if tab == "cooldowns" and not next(S.cooldownIcons) and not next(S.stackIcons) then
        say("Choose Shared Debuffs on a supported Cooldown or Utility icon to enable sharing.")
    end
    for cd, selection in pairs(S.cooldownIcons) do
        local rule = S.cooldownRule(selection)
        if S.valid(cd) and rule then
            local label = C_Spell.GetSpellName(rule.spell)
            if E.IsSecret(label) or type(label) ~= "string" or label == "" then label = tostring(rule.spell) end
            local status = trackingStatus(S.cooldownStatus[rule])
            local tone = status:find("^Unavailable") and "error" or status:find("^Tracking Active") and "accent" or "muted"
            local source = "Any Caster"
            if rule.source then
                source = "Additional Debuff Tracking (Beta) - " .. (rule.source == "personal" and "My Casts Only"
                    or rule.source == "others" and "Other Casters Only" or "Any Caster")
            end
            local priority = S.timerPriorities[rule.spell]
            if S.timerSpell(rule.spell) then
                status = status .. " - " .. (priority == "cooldown" and "Cooldown Priority"
                    or priority == "debuff" and "Debuff Priority" or "Separate Timers")
            end
            say(label .. " (Cooldown, Blizzard CDM ID " .. cd .. ") - " .. source .. " - " .. status, tone)
        end
    end
    for cd in pairs(S.stackIcons) do
        local rule = S.stackRule(cd)
        if rule then
            local source = rule.owner and "My Casts Only" or "Any Caster"
            say("Show Stacks (" .. source .. ", Blizzard CDM ID " .. cd .. ") - " .. trackingStatus(S.cooldownStatus[rule]))
        end
    end
end
SLASH_SHAREDDEBUFFSCDM1 = "/sdb"
SLASH_SHAREDDEBUFFSCDM2 = "/cdmdebuffs"
function S.runCommand(arg)
    arg = (arg or ""):lower():match("^%s*(.-)%s*$")
    if arg == "help" then
        S.showHelp(print, true)
        return
    end
    if arg == "simulate" and S.ready and not S.failed and C_AddOns.IsAddOnLoaded("SharedDebuffsDiagnostics")
        and type(SharedDebuffsDiagnosticSample) == "function" and S.toggleSimulation then
        S.toggleSimulation()
        S.openStatus(true)
        return
    end
    if arg == "testreport" and C_AddOns.IsAddOnLoaded("SharedDebuffsDiagnostics")
        and type(SharedDebuffsDiagnosticTestReport) == "function" then
        SharedDebuffsDiagnosticTestReport(function(message)
            say(message)
            S.openStatus(true)
        end)
        return
    end
    local report = command(arg)
    if report and report ~= "messages" then S.reportStatus(report, say) end
    S.openStatus(arg ~= "" and arg ~= "messages")
end
SlashCmdList.SHAREDDEBUFFSCDM = S.runCommand
local function supports(t, ...)
    if type(t) ~= "table" then return false end
    for i = 1, select("#", ...) do
        if type(t[select(i, ...)]) ~= "function" then return false end
    end
    return true
end
local function rejectStartup(message)
    S.failed = message
    say(message, "error")
    print("Shared Debuffs - " .. message .. " Use /sdb summary for status.")
end
if not E or E.IS_FOREVER ~= true or E.IS_122 then
    rejectStartup("Requires WoW Forever and a supported EllesmereUI.")
    return
end
if C_AddOns.IsAddOnLoaded("EllesmereUI_SharedDebuffs") then
    rejectStartup("Disable the old EllesmereUI_SharedDebuffs companion and reload.")
    return
end
local rankOf = S.rankOf
if type(rankOf) ~= "table" then
    rejectStartup("Missing rank data. Replace the entire SharedDebuffsCDM folder and reload.")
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
    rejectStartup("Inactive. EUI CDM or AuraKit integration changed. Tested offline with EUI CDM 10.2.5.")
    return
end
S.ns, S.AC, S.AK = ns, AC, AK
local secret = E.IsSecret
if type(S.initAuraRules) ~= "function" then
    rejectStartup("Incomplete installation. Replace the entire SharedDebuffsCDM folder and reload.")
    return
end
local valid, cooldownBar = S.initAuraRules(ns, I, rankOf, secret)

local function deactivate(cd)
    local rec = S.entries[cd]
    if rec and rec.detach then rec.detach() end
    if rec and rec.custom then S.custom[rec.sid] = nil end
    S.entries[cd] = nil
end
local function enable(cd, sid, unit, equivalent)
    local rec = {cd=cd, sid=sid, unit=unit, custom=type(cd)=="string",
        equivalent=equivalent == true and unit == "target" and S.pairMember(sid) ~= nil or nil}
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
    if blocked then say(blocked, "warning"); return end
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
        if not S.pairMember(sid) then return end
        unit = "target"
    end
    if unit ~= nil and unit ~= "player" and unit ~= "target" then return end
    deactivate(cd)
    db[cd] = nil
    if unit then
        db[cd] = {sid=sid, unit=unit, equivalent=paired}
        enable(cd, sid, unit, paired)
        if S.fixed and S.entries[cd].custom then
            say("Choice saved. Custom Spell tracking needs Automatic Layout. Use /sdb auto to enable it.")
        end
    end
    if next(S.entries) then S.releaseBar(key) else S.stopFlow() end
    S.syncTracking()
    ns.QueueReanchor()
    return true
end
local function saveCooldown(cd, selection)
    S.cooldownIcons[cd] = selection
    local saved = db.cooldownIcons or {}
    saved[cd] = selection
    db.cooldownIcons = next(saved) and saved or nil
    S.syncTracking()
    ns.QueueReanchor()
end
function S.chooseExtended(cd, sid, personal, others, key)
    if not S.ready or S.failed or not valid(cd) or not valid(sid)
        or secret(personal) or secret(others) or type(personal) ~= "boolean" or type(others) ~= "boolean" then return end
    local blocked = S.barEditBlock()
    if blocked then say(blocked, "warning"); return end
    if not personal and not others then
        local previous = S.cooldownRule(S.cooldownIcons[cd])
        if not previous or previous.viewer ~= cd or not cooldownBar(key) then return end
        saveCooldown(cd, nil)
    else
        local choice = {sid=sid, personal=personal, others=others}
        if not S.cooldownRule(choice) or not S.extendedEligible(cd, sid, key) then return end
        saveCooldown(cd, choice)
    end
    return true
end
function S.chooseCooldown(cd, sid, enabled, key, equivalent)
    if not S.ready or S.failed or secret(enabled) or type(enabled) ~= "boolean" then return end
    local blocked = S.barEditBlock()
    if blocked then say(blocked, "warning"); return end
    if enabled then
        if not S.cooldownIconEligible(cd, sid, key) then return end
        if secret(equivalent) or equivalent then return end
        saveCooldown(cd, sid)
    else
        -- Clear an existing choice by its public viewer ID, even if the
        -- current metadata would reject a new choice on that icon.
        if not valid(cd) or not valid(sid) or not cooldownBar(key) or not S.cooldownIcons[cd] then return end
        saveCooldown(cd, nil)
    end
    return true
end
local function displayAllowed(cd, sid, key)
    if not S.ready or S.failed or not valid(cd) or not valid(sid) then return end
    local blocked = S.barEditBlock()
    if blocked then say(blocked, "warning"); return end
    return S.extendedEligible(cd, sid, key) or S.cooldownIconEligible(cd, sid, key)
end
function S.choosePriority(cd, sid, mode, key)
    local spell = S.timerSpell(sid)
    if not spell or secret(mode) or (mode ~= "separate" and mode ~= "cooldown" and mode ~= "debuff")
        or not displayAllowed(cd, sid, key) then return end
    S.timerPriorities[spell] = mode ~= "separate" and mode or nil
    db.timerPriorities = next(S.timerPriorities) and S.timerPriorities or nil
    S.syncCooldown()
    return true
end
function S.chooseStacks(cd, sid, enabled, key)
    local rule = valid(sid) and S.cooldownRule(sid)
    if not S.ready or S.failed or not valid(cd) or not rule or not rule.myStacks
        or secret(enabled) or type(enabled) ~= "boolean" then return end
    if enabled then
        if not displayAllowed(cd, sid, key) then return end
    elseif S.barEditBlock() or not cooldownBar(key) or S.cooldownRule(S.stackIcons[cd]) ~= rule then
        return
    end
    S.stackIcons[cd] = enabled and sid or nil
    db.stackIcons = next(S.stackIcons) and S.stackIcons or nil
    S.syncTracking()
    ns.QueueReanchor()
    return true
end
function S.reset()
    if S.stopFlow then S.stopFlow() end
    S.fixed = false
    for cd in pairs(S.entries) do deactivate(cd) end
    wipe(S.cooldownIcons)
    wipe(S.timerPriorities)
    wipe(S.stackIcons)
    db.timerPriorities, db.stackIcons = nil, nil
    db.layout, db.cooldownIcons = nil, nil
    for id in pairs(db) do
        if valid(id) or (not secret(id) and type(id) == "string" and id:match("^s%d+$")) then
            db[id] = nil
        end
    end
    S.syncTracking()
    ns.QueueReanchor()
end
local load = CreateFrame("Frame")
load:RegisterEvent("ADDON_LOADED")
load:SetScript("OnEvent", function(self, _, addon)
    if addon ~= name then return end
    self:UnregisterAllEvents()
    if not (S.syncTracking and S.afterCombat and S.retryFlow and S.invalidateFlowSpell and S.installMenu
        and S.initIcon and S.styleFor and S.syncCooldown and S.scheduleCooldowns
        and S.trackGlows and S.initBars and S.barCommand and S.refreshBars and S.makeBarArt) then
        rejectStartup("Incomplete installation. Replace the entire SharedDebuffsCDM folder and reload.")
        return
    end
    if type(SharedDebuffsCDMDB) ~= "table" then SharedDebuffsCDMDB = {} end
    db = SharedDebuffsCDMDB
    S.fixed = db.layout == "fixed"
    if not secret(db.timerPriorities) and type(db.timerPriorities) == "table" then
        for spell, mode in pairs(db.timerPriorities) do
            if valid(spell) and S.timerSpell(spell) == spell and not secret(mode)
                and (mode == "cooldown" or mode == "debuff") then S.timerPriorities[spell] = mode end
        end
    end
    if not secret(db.stackIcons) and type(db.stackIcons) == "table" then
        for cd, sid in pairs(db.stackIcons) do
            local rule = valid(sid) and S.cooldownRule(sid)
            if valid(cd) and rule and rule.myStacks then S.stackIcons[cd] = sid end
        end
    end
    db.timerPriorities = next(S.timerPriorities) and S.timerPriorities or nil
    db.stackIcons = next(S.stackIcons) and S.stackIcons or nil
    local cooldowns, saved = db.cooldownIcons, {}
    if not secret(cooldowns) and type(cooldowns) == "table" then
        for cd, selection in pairs(cooldowns) do
            if valid(cd) and not secret(selection) then
                -- Legacy disarm groups narrow to the selected cooldown spell.
                local sid = selection
                if type(selection) == "table" then
                    sid = selection.sid
                    if not valid(sid) or (sid ~= 676 and sid ~= 14251)
                        or secret(selection.equivalent) or selection.equivalent ~= true then sid = nil end
                end
                local mode = S.cooldownRule(selection)
                if mode and mode.viewer == cd then
                    S.cooldownIcons[cd], saved[cd] = selection, selection
                elseif S.cooldownRule(sid) then
                    S.cooldownIcons[cd], saved[cd] = sid, selection
                elseif valid(sid) and sid == 12809 then
                    saved[cd] = sid -- Inactive Concussion Blow choice retained for rollback.
                end
            end
        end
    end
    db.cooldownIcons = next(saved) and saved or nil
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
