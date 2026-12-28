if EUI_CLIENT_BLOCKED then return end
local _, S = ...
if S.failed then return end
local choices = {target = true, others = true, player = true, equivalent = true, default = true}
local settings, database

S.equivalentLabel = "Any Caster + Equivalents (Beta)"
function S.groupLabel(sid)
    local member = S.pairMember(sid)
    return member and member.related and "Any Caster + Related Effects (Beta)" or S.equivalentLabel
end

local function sourceUnit(choice)
    return (choice == "equivalent" or choice == "others") and "target" or choice
end

function S.initBars(db)
    database = db
    settings = type(db.bars) == "table" and db.bars or {}
end

function S.hasBarChoices()
    return settings and next(settings) ~= nil
end

local function activeBars()
    local ns = S.ns
    if S.failed or not settings or not ns or not ns.GetTrackedBuffBars or not ns.TBBBarGroupID
        or not ns.GetActiveProfileName or not ns.GetActiveSpecKey then return end
    local profile, spec = ns.GetActiveProfileName(), ns.GetActiveSpecKey()
    if type(profile) ~= "string" or profile == "" or type(spec) ~= "string" or spec == "" then return end
    local tracked = ns.GetTrackedBuffBars()
    if tracked and type(tracked.bars) == "table" then
        return tracked.bars, profile, spec
    end
end

local function profileChoices(profile, spec, create)
    if create then database.bars = settings end
    local profileSettings = settings[profile]
    if type(profileSettings) ~= "table" then
        if not create then return end
        profileSettings = {}
        settings[profile] = profileSettings
    end
    local specSettings = profileSettings[spec]
    if type(specSettings) ~= "table" then
        if not create then return end
        specSettings = {}
        profileSettings[spec] = specSettings
    end
    return specSettings
end

-- CDM has no saved bar ID. A unique configured spell per profile and spec
-- stays identifiable when the same aura moves to another slot.
local function ownsAura(cfg)
    return cfg.trackType ~= "cooldown" and S.valid(cfg.spellID)
end

local function duplicateSpell(bars, index, spellID)
    for i, cfg in ipairs(bars) do
        if i ~= index and ownsAura(cfg) and cfg.spellID == spellID then return true end
    end
end

local function hasSound(key)
    return key and key ~= "" and key ~= "none"
end

local function equivalentBlock(bars, index, spellID)
    if not S.pairMember(spellID) then return "spell has no supported equivalent debuff" end
    local function conflicts(id)
        return S.pairConflict(spellID, id)
    end
    local reason = S.pairMember(spellID).related and "related effect is tracked by another enabled bar"
        or "equivalent debuff is tracked by another enabled bar"
    for i, other in ipairs(bars) do
        if i ~= index and other.enabled ~= false and other.trackType ~= "cooldown" then
            if conflicts(other.spellID) or conflicts(other.baseSpellID) then return reason end
            if S.pairConflict(spellID, other.spellID, true) then
                local _, profile, spec = activeBars()
                local saved = profile and profileChoices(profile, spec)
                if saved and saved[other.spellID] == "equivalent" then return reason end
            end
            if type(other.spellIDs) == "table" and not EllesmereUI.IsSecret(other.spellIDs) then
                for _, id in ipairs(other.spellIDs) do
                    if conflicts(id) then return reason end
                end
            end
        end
    end
end

local cooldownHint = "This bar tracks a cooldown. To share a buff or debuff, select the spell under Buffs"

local function unsupported(bars, index, cfg, choice)
    if cfg.trackType == "cooldown" then return cooldownHint end
    if cfg.popularKey or cfg.glowBased or cfg.spellIDs then return "choose a single aura spell" end
    if not S.valid(cfg.spellID) then return "assign a spell with a real aura" end
    if cfg.enabled == false then return "disabled in EUI CDM" end
    if duplicateSpell(bars, index, cfg.spellID) then return "spell ID is used by multiple bars" end
    if S.needsNativeTimer and S.needsNativeTimer(nil, cfg.spellID) then return "uses a native EUI CDM timer" end
    if hasSound(cfg.buffActiveSoundKey) or hasSound(cfg.buffLostSoundKey) then
        return "turn off gain and loss sounds"
    end
    if cfg.stackThresholdEnabled then return "turn off stack threshold colors" end
    if cfg.hideWhenInactive == false then return "enable Hide When Inactive" end
    local vis = cfg.barVisibility
    if (vis and vis ~= "always" and vis ~= "in_combat")
        or (type(cfg.visibilityModes) == "table" and next(cfg.visibilityModes)) then
        return "use Always or In Combat visibility"
    end
    local keys = EllesmereUI and EllesmereUI.VIS_OPT_KEYS
    if keys then
        for _, key in ipairs(keys) do
            if cfg[key] then return "turn off additional visibility conditions" end
        end
    end
    if choice == "equivalent" then return equivalentBlock(bars, index, cfg.spellID) end
end

local function savedChoice(cfg, profile, spec)
    if not ownsAura(cfg) then return end
    local specSettings = profileChoices(profile, spec)
    local unit = specSettings and specSettings[cfg.spellID]
    if unit ~= "default" and choices[unit] then return unit end
end

-- The page's SelectedTBB getter returns the actual config. Do not infer
-- which spell is selected from a translated label or the group anchor.
function S.barChoiceState(cfg, choice)
    if not cfg then return end
    local bars, profile, spec = activeBars()
    if not bars then return end
    for index, bar in ipairs(bars) do
        if bar == cfg then
            local current = savedChoice(cfg, profile, spec)
            return index, current, unsupported(bars, index, cfg, choice or current), profile, spec
        end
    end
end

function S.barEditBlock()
    if InCombatLockdown() then return "Change tracking outside combat." end
    local editing = EllesmereUI.SpecOverrides_EditSessionActive
    if type(editing) == "function" and editing() then
        return "Finish editing spec overrides before changing tracking."
    end
end

-- A saved choice belongs to an aura bar. Even if CDM changes make it
-- unsupported, allow opening the menu (nil choice) and clearing it.
function S.barChoiceBlock(current, choice, reason)
    if not reason then return end
    if current and current ~= "default" and (choice == nil or choice == "default") then return end
    if reason == cooldownHint then
        return "You selected the cooldown version of this spell. To track its debuff duration, reselect it from the Buffs section."
    end
    return "Shared Debuffs unavailable - " .. reason .. "."
end

-- Revalidate for both menu clicks and slash commands.
function S.setBarChoice(cfg, unit, deferMenu)
    local blocked = S.barEditBlock()
    if blocked or not choices[unit] then return false, blocked end
    local index, current, reason, profile, spec = S.barChoiceState(cfg, unit)
    if not index then return false end
    local unavailable = S.barChoiceBlock(current, unit, reason)
    if unavailable then return false, unit == "equivalent" and ownsAura(cfg) and unavailable or nil end
    if unit == "default" then
        if not current then return false end
        local specSettings = profileChoices(profile, spec)
        specSettings[cfg.spellID] = nil
        if not next(specSettings) then settings[profile][spec] = nil end
        if not next(settings[profile]) then settings[profile] = nil end
        if not next(settings) then database.bars = nil end
    else
        profileChoices(profile, spec, true)[cfg.spellID] = unit
    end
    S.refreshBars()
    if not deferMenu and S.refreshBarMenu then S.refreshBarMenu() end
    return true
end

function S.barCombatOnly(cfg)
    return cfg.onlyInCombat or cfg.barVisibility == "in_combat"
end

-- Prioritize source choices while the user is setting up a group. Keep
-- spell names and message formatting out of the layout path.
local function groupConflict(bars, index, profile, spec, unit)
    local cfg = bars[index]
    local gid = S.ns.TBBBarGroupID(cfg)
    if gid == 0 or cfg.enabled == false then return end
    local combatOnly, mismatch = S.barCombatOnly(cfg)
    for i, other in ipairs(bars) do
        if i ~= index and other.enabled ~= false and S.ns.TBBBarGroupID(other) == gid then
            local otherUnit = savedChoice(other, profile, spec)
            if sourceUnit(otherUnit) ~= sourceUnit(unit) then return "source", i, otherUnit end
            if unit and S.barCombatOnly(other) ~= combatOnly then mismatch = mismatch or i end
        end
    end
    if mismatch then return "visibility", mismatch end
end

function S.barSource(cfg, index)
    local bars, profile, spec = activeBars()
    if not cfg or not index or not bars or bars[index] ~= cfg then return end
    local unit = savedChoice(cfg, profile, spec)
    if not unit then return end
    local reason = unsupported(bars, index, cfg, unit)
    if reason then return nil, reason end
    local conflict = groupConflict(bars, index, profile, spec, unit)
    if conflict == "source" then return nil, "Group sources differ" end
    if conflict then return nil, "Group visibility differs" end
    return sourceUnit(unit), nil, unit == "equivalent" or nil, unit == "others" or nil
end

local function spellLabel(cfg, index)
    if not S.valid(cfg.spellID) then return index and ("Bar " .. index) or "(unassigned)" end
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(cfg.spellID)
    local secret = (EllesmereUI and EllesmereUI.IsSecret) or issecretvalue
    if (not secret or not secret(name)) and type(name) == "string" and name ~= "" then
        if index then return name end
        return "(" .. name .. ", " .. cfg.spellID .. ")"
    end
    if index then return "Bar " .. index end
    return "(" .. cfg.spellID .. ")"
end

S.barSourceLabels = {default="EUI CDM Default", target="Any Caster (Target)",
    others="Other Casters Only", player="Any Caster (Player)"}

local function sourceLabel(choice, cfg)
    return choice == "equivalent" and S.groupLabel(cfg.spellID) or S.barSourceLabels[choice]
end

function S.barExpansionLabel(spell)
    local member = S.pairMember(spell)
    return member and member.related and "Related Effects" or "Equivalent Debuffs"
end

function S.barResetHint()
    if S.barUsesChecklist and S.barUsesChecklist() then
        return "Clear all checkboxes under Shared Debuffs to restore EUI CDM Default."
    end
    return "Choose EUI CDM Default under Shared Debuffs."
end

function S.barGuidance(cfg, index)
    local bars, profile, spec = activeBars()
    if not bars or bars[index] ~= cfg then return end
    local unit = savedChoice(cfg, profile, spec)
    local conflict, i, otherUnit = groupConflict(bars, index, profile, spec, unit)
    if not conflict then return end
    local other = bars[i]
    local a, b = spellLabel(cfg, index), spellLabel(other, i)
    if conflict == "source" then
        if not unit then a, b, unit, otherUnit, i = b, a, otherUnit, unit, index end
        local reason = unsupported(bars, i, bars[i])
        if reason then
            return "Tracking Paused. Check " .. b .. " before changing Shared Debuffs (" .. reason .. ")"
        end
        if not otherUnit then
            return "Tracking Paused. To use the same source as " .. a .. ", set Shared Debuffs to "
                .. sourceLabel(sourceUnit(unit)) .. " on " .. b
        end
        return "Tracking Paused. " .. a .. " uses " .. sourceLabel(unit, cfg) .. " and " .. b .. " uses "
            .. sourceLabel(otherUnit, other) .. ". Set Shared Debuffs to the same source on both bars"
    end
    local first = S.barCombatOnly(cfg) and "In Combat" or "Always"
    local second = S.barCombatOnly(other) and "In Combat" or "Always"
    local restore = unit == "equivalent" and S.barUsesChecklist and S.barUsesChecklist()
        and S.barExpansionLabel(cfg.spellID) or sourceLabel(unit, cfg)
    return "Tracking Paused. " .. a .. " uses " .. first .. " and " .. b .. " uses " .. second
        .. ". " .. S.barResetHint() .. " Match visibility, then reselect " .. restore
end

local function report(bars, index, cfg, profile, spec, emit)
    local unit = savedChoice(cfg, profile, spec)
    local reason = unsupported(bars, index, cfg, unit)
    if not reason and unit then
        reason = (S.barStatus and S.barStatus(index, cfg)) or "Waiting for EUI CDM"
    end
    local tone = reason == "shared" and "accent" or (reason and "warning" or "normal")
    local source = sourceLabel(unit or "default", cfg)
    if reason == "shared" then reason = "Tracking Active" end
    emit("Tracking Bar " .. index .. " " .. spellLabel(cfg) .. " - " .. source
        .. (reason and (" (" .. reason .. ")") or "") .. ".", tone, cfg, index, profile, spec)
end

local function usage()
    S.say("Use /sdb bars or /sdb bar INDEX target|others|player|equivalent|default.", "warning")
end

function S.barCommand(arg, emit)
    emit = emit or S.say
    arg = (arg or ""):lower():match("^%s*(.-)%s*$")
    local command = arg:match("^(%S+)")
    if command ~= "bar" and command ~= "bars" then return false end
    local indexText, unit = arg:match("^bar%s+(%d+)%s+(%a+)$")
    if arg ~= "bars" and not (indexText and choices[unit]) then
        usage()
        return true
    end
    if InCombatLockdown() then
        emit("Use Tracking Bar commands out of combat.", "warning")
        return true
    end
    if S.failed then
        emit(S.failed, "error")
        return true
    end
    local bars, profile, spec = activeBars()
    if not bars or not bars[1] then
        emit("No Tracking Bars are available in the active EUI CDM profile.")
        return true
    end
    if arg == "bars" then
        for index, cfg in ipairs(bars) do report(bars, index, cfg, profile, spec, emit) end
        return true
    end

    local index = tonumber(indexText)
    local cfg = index and bars[index]
    if not cfg then
        S.say("Tracking Bar index is out of range. Use /sdb bars.", "error")
        return true
    end
    local _, blocked = S.setBarChoice(cfg, unit)
    if blocked then
        S.say(blocked, "warning")
        return true
    end
    report(bars, index, cfg, profile, spec, emit)
    return true
end
