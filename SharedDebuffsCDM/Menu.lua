if EUI_CLIENT_BLOCKED then return end
-- The CDM options module loads on demand. Its settings picker is pooled
-- and rebuilt each time. Append one pooled row to that build only.
local addonName, S = ...
if S.failed then return end
local E, ns, valid = EllesmereUI, S.ns, S.valid
local secret = E.IsSecret
local function spellPreview(anchor)
    local item, tooltipItem = anchor._previewItemID, anchor._previewTipItemID
    return not secret(item) and not secret(tooltipItem) and not item and not tooltipItem
end
local function catalogueID(sid)
    -- Extra buff bars and hosted spells may have just a rank in the preview.
    -- Only accept an unambiguous match in the tracked icon catalogue.
    local function matches(id)
        return valid(id) and S.sameRankFamily(sid, id)
    end
    local found
    for _, item in ipairs(ns.EnumerateCDMViewerSpells(true)) do
        if valid(item.cdID) then
            local hit = matches(item.sid)
            if not hit then
                local info = S.info(item.cdID)
                if info then
                    hit = matches(info.spellID) or matches(info.overrideSpellID) or matches(info.overrideTooltipSpellID)
                    local links = info.linkedSpellIDs
                    if not hit and type(links) == "table" and not secret(links) then
                        for i = 1, #links do if matches(links[i]) then hit = true; break end end
                    end
                end
            end
            if hit then
                if found and found ~= item.cdID then return nil, "ambiguous" end
                found = item.cdID
            end
        end
    end
    return found
end

local function cooldownCatalogueID(spell, diagnosticID)
    local found
    local function collect(entries)
        for _, item in ipairs(entries or {}) do
            local match
            if diagnosticID then
                local ranks = S.rankOf[diagnosticID]
                match = valid(item.sid) and (item.sid == diagnosticID or (ranks and ranks == S.rankOf[item.sid]))
            else
                local family = S.extendedRule(item.sid)
                match = (family and family.spell or S.cooldownSpell(item.sid)) == spell
            end
            if match then
                if not valid(item.cdID) then return false, "missing" end
                if found and found ~= item.cdID then return false, "ambiguous" end
                found = item.cdID
            end
        end
        return true
    end
    if ns.EnumerateCDMViewerSpells then
        local ok, reason = collect(ns.EnumerateCDMViewerSpells(false))
        if not ok then return nil, reason end
    end
    if ns.EnumerateCDMSettingsCatalog then
        local ok, reason = collect(ns.EnumerateCDMSettingsCatalog(ns.CDM_ICON_CD_CATS))
        if not ok then return nil, reason end
    end
    return found
end

local function checkboxRow(row, label, selected, hint, toggle)
    local box = row:CreateTexture(nil, "BACKGROUND")
    box:SetSize(14, 14)
    box:SetPoint("RIGHT", row, "RIGHT", -9, 0)
    box:SetColorTexture(.55, .49, .41, 1)
    local fill = row:CreateTexture(nil, "BORDER")
    fill:SetSize(12, 12)
    fill:SetPoint("CENTER", box, "CENTER")
    fill:SetColorTexture(.09, .08, .07, 1)
    local check = row:CreateTexture(nil, "OVERLAY")
    check:SetSize(19, 19)
    check:SetPoint("CENTER", box, "CENTER")
    check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    check:SetShown(selected)
    label:SetTextColor(1, .66, .34, 1)
    if E.ShowWidgetTooltip and E.HideWidgetTooltip then
        row:SetScript("OnEnter", function(self) E.ShowWidgetTooltip(self, hint) end)
        row:SetScript("OnLeave", E.HideWidgetTooltip)
    end
    row:SetScript("OnClick", function()
        if toggle(not selected) then
            selected = not selected
            check:SetShown(selected)
        end
    end)
end

-- Only unexpected catalogue or metadata failures need a maintainer report.
-- Configuration problems should be actionable without leaving the game.
-- Tooltip only. Periodic debuffs with repeated cross-caster overlap
-- in docs/SPELL_CONFIDENCE.md, keyed by the first rank in RankData.
local separateDebuffs = {
    [8921]=true, [5570]=true, [1822]=true, [1079]=true, -- Moonfire, Insect Swarm, Rake, Rip
    [772]=true, [703]=true, [1978]=true, [8050]=true, -- Rend, Garrote, Serpent Sting, Flame Shock
    [589]=true, [2944]=true, [172]=true, [348]=true, [18265]=true, -- Pain, Plague, Corruption, Immolate, Siphon Life
}
local reasons = {
    separate = "Different players can apply this debuff independently. Each player has a separate timer, so sharing is unavailable on this cooldown icon. To track your own debuff, look under Buffs.",
    disabled = "Enable this bar in CDM to use Shared Debuffs.",
    bar = "Choose an enabled Cooldowns, Utility or Buffs bar.",
    custom = "Custom cooldowns cannot share timers. Choose the native CDM spell.",
    group = "Use a single native spell instead of a custom spell group.",
    duration = "Remove the custom spell duration to use the native aura.",
    hosted = "Choose the matching aura on a Buffs bar.",
    customBuff = "Choose a single aura without a custom timer on a Buffs bar.",
    native = "CDM controls this spell's timer. Sharing is unavailable.",
    unsupported = "Shared Debuffs does not support this cooldown. Check under Buffs for a trackable aura.",
    missingSpell = "The preview has no usable spell ID. Reopen CDM and select the native spell.",
    missing = "No matching Blizzard CDM entry was found for this spell. Check that the spell is listed in Blizzard CDM, then reopen this menu.",
    ambiguous = "Multiple CDM entries match this spell. Shared Debuffs cannot choose safely. Try the original icon on its native bar.",
    barData = "EllesmereUI did not return this bar's spell settings. Close options, /reload and try again.",
    mismatch = "The preview spell and Blizzard CDM entry do not match. Try the original spell on its native CDM bar.",
    metadata = "Blizzard did not return details for this CDM entry. Close options, /reload and try again.",
    category = "CDM returned an unexpected category for this cooldown. Select its native Cooldowns or Utility entry.",
    aura = "CDM did not confirm a trackable aura for this cooldown. Look for the spell under Buffs instead.",
    target = "CDM did not confirm an enemy debuff for this cooldown. Check for an aura under Buffs.",
    selfAura = "CDM identifies this aura as affecting you instead of your target. Look for its Buffs entry to track it on yourself.",
    flags = "CDM's aura flags are unavailable or differ from the supported settings. Try /reload and recheck the native icon.",
    hideAura = "Blizzard hides this cooldown's aura (HideAura). There is no toggle in Shared Debuffs. If the spell appears under Buffs, add it there and choose Shared Debuffs > Any Caster.",
}
local reportable = {
    missingSpell=true, missing=true, ambiguous=true, barData=true, mismatch=true,
    metadata=true, category=true, aura=true, target=true, selfAura=true, flags=true, hideAura=true,
}

-- Never serialize a viewer table, profile, chat history or a secret value.
local function field(value)
    if secret(value) then return "restricted" end
    if type(value) == "number" or type(value) == "boolean" then return tostring(value) end
    return "unknown"
end
local function textField(value)
    if secret(value) or type(value) ~= "string" then return "unknown" end
    return (value:gsub("[|%c]", " "))
end
local function details(reason, sid, cd, bar, sample)
    -- Some cooldown previews omit the viewer ID. Resolve only for display,
    -- never pass this result into tracking or saved choices.
    if not valid(cd) and valid(sid) and (reason == "separate" or reason == "unsupported") then
        local ok, found = pcall(cooldownCatalogueID, nil, sid)
        if ok then cd = found end
    end
    local info = sample or S.info(cd) or {}
    local name = valid(sid) and C_Spell.GetSpellName(sid)
    local get = C_AddOns.GetAddOnMetadata
    return table.concat({
        "Shared Debuffs " .. textField(get(addonName, "Version"))
            .. " / CDM " .. textField(get("EllesmereUICooldownManager", "Version")),
        "Spell " .. textField(name) .. " / Spell ID " .. field(sid) .. " / Bar " .. bar,
        "CDM ID " .. field(cd) .. " / CDM spell " .. field(info.spellID)
            .. ((secret(info.overrideSpellID) or valid(info.overrideSpellID)) and " / Override " .. field(info.overrideSpellID) or ""),
        "Has aura " .. field(info.hasAura) .. " / Self aura " .. field(info.selfAura),
        "Category " .. field(info.category) .. " / Flags " .. field(info.flags),
        "Failed check (" .. reason .. ") " .. reasons[reason],
    }, "\n")
end

function SharedDebuffsShowTestReport(sid, cd, sample)
    if InCombatLockdown() or not S.ready or S.failed then error("Test unavailable") end
    S.openSpellReport(details("hideAura", sid, cd, "cooldowns", sample), true)
end

-- Use one listener only during a hover. The picker recycles its buttons.
local shiftListener, hintOwner, redrawHint
local function leaveHint(row)
    if hintOwner ~= row then return end
    hintOwner, redrawHint = nil, nil
    shiftListener:UnregisterAllEvents()
    E.HideWidgetTooltip()
end

local function watchHint(row, redraw)
    if not shiftListener then
        shiftListener = CreateFrame("Frame")
        shiftListener:SetScript("OnEvent", function(_, _, key)
            if hintOwner and (key == "LSHIFT" or key == "RSHIFT") then
                if hintOwner:IsVisible() and hintOwner:IsMouseOver() then redrawHint(hintOwner)
                else leaveHint(hintOwner) end
            end
        end)
    end
    hintOwner, redrawHint = row, redraw
    shiftListener:RegisterEvent("MODIFIER_STATE_CHANGED")
end

-- Session-only menu test. The live viewer and tracking rules never see the sample.
local simulation
function S.toggleSimulation()
    local blocked = S.barEditBlock()
    if blocked then S.say(blocked) return end
    if simulation then
        simulation = nil
        S.simulating = nil
        S.say("Simulation off. Reopen the Faerie Fire menu for normal settings.")
    else
        simulation = SharedDebuffsDiagnosticSample()
        S.simulating = true
        S.say("Simulation on. Right-click native Faerie Fire in Cooldowns and open Shared Debuffs (Test) > Why unavailable?")
        S.say("Use /sdb simulate again or /reload to stop. Tracking is unchanged.")
    end
end

local function extend(anchor, key, index, _, __, settingsOnly)
    if not settingsOnly or not anchor or not index or not S.ready or S.failed or S.barEditBlock()
        or secret(key) or type(key) ~= "string" then return end
    local env = ns._CDMO_OptEnv
    local menu = env and env.optState and env.optState._spellPickerMenu
    if not menu or not menu:IsShown() or menu._anchorFrame ~= anchor then return end
    local bd = ns.barDataByKey[key]
    if not bd or secret(bd.barType) or (bd.barType ~= "cooldowns" and bd.barType ~= "utility"
        and bd.barType ~= "buffs") then return end
    local hosted, sid, previewCD = anchor._previewHostedBuff, anchor._previewSpellID, anchor._previewCdID
    if secret(hosted) or secret(sid) or secret(previewCD) or not spellPreview(anchor) then return end
    -- Do not decorate empty slots, negative item markers or unrelated menus.
    if not valid(sid) and not ((sid == nil or sid == 0) and valid(previewCD)) then return end
    local cooldown = bd.barType ~= "buffs" and not hosted
    local custom, cd, unit, info, saved, active, spell, cooldownEligible, extended
    local stackChoice, stackSaved, resetReason
    local inferred = cooldown and previewCD == nil
    local function resolve()
        cd = previewCD
        if not bd.enabled then return "disabled" end
        if not S.eligible(bd) then return "bar" end
        if not valid(sid) then return "missingSpell" end
        if cooldown then
            extended = S.extendedRule(sid)
            spell = extended and extended.spell or S.cooldownSpell(sid)
            unit = "target"
            local problem
            -- Plain previews on older CDM builds can carry only the spell ID.
            if inferred and spell then
                local ok
                ok, cd, problem = pcall(cooldownCatalogueID, spell)
                if not ok then cd = nil; problem = "metadata" end
            end
            if not valid(cd) or (extended and cd ~= extended.viewer) then
                local _, config = S.plainCooldown(sid, key)
                return config or problem or (not spell and "unsupported") or (valid(cd) and "mismatch" or "missing")
            end
            if extended then cooldownEligible, problem = S.extendedEligible(cd, sid, key)
            else cooldownEligible, problem = S.cooldownIconEligible(cd, sid, key) end
            saved = S.cooldownIcons[cd]
            stackChoice, stackSaved = S.cooldownRule(sid), S.stackIcons[cd]
            if not cooldownEligible and not saved and not (stackChoice and stackChoice.myStacks
                and S.cooldownRule(stackSaved) == stackChoice) then
                if not spell then
                    local _, config = S.plainCooldown(sid, key)
                    if config then return config end
                    -- An unknown preview rank on a supported viewer is worth reporting.
                    local viewer = S.info(cd)
                    if viewer and (S.cooldownSpell(viewer.spellID) or S.extendedRule(viewer.spellID)) then
                        return "mismatch"
                    end
                end
                return problem or "unsupported"
            end
            if not cooldownEligible then resetReason = problem or "unsupported" end
            local rule = S.cooldownRule(saved)
            -- Preserve the reset path for a saved choice on a recycled viewer.
            if saved and extended and (not rule or rule.viewer ~= cd) then
                cooldownEligible, resetReason = false, resetReason or "mismatch"
            end
            if rule and rule.spell == spell then active = rule end
        else
            local ok, data = pcall(ns.GetBarSpellData, key)
            if not ok or secret(data) then return "barData" end
            if data and data.spellDurations and (data.spellDurations[sid] or 0) > 0 then return "duration" end
            custom = data and data.customSpellIDs and data.customSpellIDs[sid]
            if custom then
                if bd.barType ~= "buffs" or valid(previewCD) or not S.isCustomAura(data, sid) then return "customBuff" end
                cd = "s" .. sid
            else
                if not valid(cd) then
                    local found, id, problem = pcall(catalogueID, sid)
                    if not found then return "metadata" end
                    if not valid(id) then return problem or "missing" end
                    cd = id
                end
                info = S.info(cd)
                unit = S.unitOf(info, sid)
            end
            saved, active = S.savedIcon(cd), S.entries[cd]
        end
    end
    local reason = resolve()
    local sample
    if simulation and cooldownEligible and cd == 200548 and spell == 770 then
        sample, reason = simulation, "hideAura"
    end
    if reason == "unsupported" then
        local ranks = S.rankOf[sid]
        if separateDebuffs[ranks and ranks[1] or sid] then reason = "separate" end
    end
    local native = not reason and S.needsNativeTimer(info, sid)
    if native then
        if saved then resetReason = "native" else reason = "native" end
    end
    local personalOnly = native or (cooldown and not cooldownEligible)
    local member = not personalOnly and not cooldown and S.pairMember(sid)
    local paired = member and (unit ~= "player" or not member.ids[sid])
    local make, generation = E._Pool.CreateFrame, E._Pool.Gen
    local anchorGen = menu._anchorGen
    local height, H = menu:GetHeight(), 26
    local r, g, b = E.GetAccentColor()
    local function button(parent, offset, caption, selected)
        local row = make("Button", nil, parent)
        row:SetHeight(H)
        row:SetPoint("TOPLEFT", parent, "TOPLEFT", 1, -offset)
        row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -1, -offset)
        row:SetFrameLevel(parent:GetFrameLevel() + 2)
        local label = row:CreateFontString(nil, "OVERLAY")
        label:SetFont(env.FONT_PATH, 11, env.GetCDMOptOutline())
        label:SetPoint("LEFT", row, "LEFT", 10, 0)
        label:SetJustifyH("LEFT")
        label:SetText(caption)
        if selected then label:SetTextColor(r,g,b,1)
        else label:SetTextColor(E.TEXT_DIM_R or .7, E.TEXT_DIM_G or .7, E.TEXT_DIM_B or .7, E.TEXT_DIM_A or .85) end
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1,1,1,E.DD_ITEM_HL_A or .08)
        return row, label
    end
    local function arrow(row)
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(10,10)
        icon:SetPoint("RIGHT", row, "RIGHT", -8, 0)
        icon:SetTexture("Interface\\AddOns\\EllesmereUI\\media\\icons\\right-arrow.png")
        icon:SetAlpha(.7)
    end
    local function panel(parent, row, width, count, left)
        local frame = make("Frame", nil, parent)
        frame:SetFrameStrata("FULLSCREEN_DIALOG")
        frame:SetFrameLevel(parent:GetFrameLevel() + 5)
        frame:SetClampedToScreen(true)
        frame:EnableMouse(true)
        frame:SetSize(width, count * H + 8)
        if left then frame:SetPoint("TOPRIGHT", row, "TOPLEFT", -2, 0)
        else frame:SetPoint("TOPLEFT", row, "TOPRIGHT", 2, 0) end
        local bg = frame:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(E.DD_BG_R or .075, E.DD_BG_G or .113, E.DD_BG_B or .141, E.DD_BG_HA or .98)
        if E.MakeRoundedBorder then E.MakeRoundedBorder(frame,1,1,1,E.DD_BRD_A or .2,bg,nil,true) end
        return frame
    end
    -- A saved, now-ineligible choice still needs its ordinary reset action.
    local explain, extraRows
    if reason or resetReason then
        local problem = reason or resetReason
        local bar = hosted and "hosted buff" or bd.barType
        local canReport = reportable[problem]
        extraRows = canReport and 2 or 1
        local function fresh()
            return (not sample or sample == simulation) and S.ready and not S.failed and not S.barEditBlock()
                and env.optState._spellPickerMenu == menu and menu:IsShown() and menu._anchorFrame == anchor
                and (not generation or generation(anchor) == anchorGen)
                and ns.barDataByKey[key] == bd and spellPreview(anchor)
                and not secret(anchor._previewHostedBuff) and anchor._previewHostedBuff == hosted
                and not secret(anchor._previewSpellID) and anchor._previewSpellID == sid
                and not secret(anchor._previewCdID) and anchor._previewCdID == previewCD
        end
        local function drawHint(self)
            if not fresh() then leaveHint(self); return end
            local text = reasons[problem]
            if IsShiftKeyDown and IsShiftKeyDown() then
                text = details(problem, sid, cd, bar, sample)
            else
                text = text .. "\nHold Shift for spell details."
            end
            if sample then text = "SIMULATED - Faerie Fire test\n" .. text end
            E.ShowWidgetTooltip(self, text)
        end
        local function hint(self)
            if not E.ShowWidgetTooltip or not E.HideWidgetTooltip then return end
            watchHint(self, drawHint)
            drawHint(self)
        end
        explain = function(sub, y)
            local why = button(sub, y, "Why unavailable?")
            why:SetScript("OnEnter", hint)
            why:SetScript("OnLeave", leaveHint)
            why:SetScript("OnHide", leaveHint)
            if not canReport then return end
            local report = button(sub, y + H, "Report Spell Issue", true)
            report:SetScript("OnClick", function()
                if not fresh() or menu._openSub ~= sub or not sub:IsShown() then return end
                local text = details(problem, sid, cd, bar, sample)
                if E.HideWidgetTooltip then E.HideWidgetTooltip() end
                menu:Hide()
                S.openSpellReport(text, sample ~= nil)
            end)
        end
        if reason then
            local row, title = button(menu, height - 4, "Shared Debuffs (Unavailable)")
            if sample then title:SetText("Shared Debuffs (Test)") end
            title:SetTextColor(.68, .68, .68, 1)
            local sub
            local function openReason()
                if not fresh() then return end
                if menu._openSub and menu._openSub ~= sub then menu._openSub:Hide() end
                if not canReport then
                    menu._openSub = nil
                    hint(row)
                    return
                end
                if not sub then
                    local right = row:GetRight()
                    sub = panel(menu, row, 190, 2, right and right + 194 > UIParent:GetWidth())
                    explain(sub, 4)
                end
                menu._openSub = sub
                sub:Show()
            end
            if canReport then arrow(row) end
            row:SetScript("OnEnter", openReason)
            row:SetScript("OnClick", openReason)
            row:SetScript("OnLeave", leaveHint)
            row:SetScript("OnHide", leaveHint)
            menu:SetHeight(height + H)
            return
        end
    end
    local activeChoice
    if active then activeChoice = active.equivalent and "equivalent" or (cooldown and unit or active.unit) end
    -- EUI can dress the same button for another spell while this menu is open.
    local function current()
        if simulation and cooldown and cd == 200548 then return false end
        if S.failed or not menu:IsShown() or menu._anchorFrame ~= anchor
            or (generation and generation(anchor) ~= anchorGen)
            or not valid(anchor._previewSpellID) or anchor._previewSpellID ~= sid
            or secret(anchor._previewCdID) or anchor._previewCdID ~= previewCD then return false end
        if cooldown then
            local selection, hostedNow = S.cooldownIcons[cd], anchor._previewHostedBuff
            return env.optState._spellPickerMenu == menu and not secret(hostedNow) and not hostedNow and spellPreview(anchor)
                and selection == saved and S.stackIcons[cd] == stackSaved
        end
        return S.entries[cd] == active and S.savedIcon(cd) == saved
    end
    local main, mainLabel = button(menu, height - 4, "Shared Debuffs", not not active)
    mainLabel:SetTextColor(.22, .86, .76, 1)
    local priority = cooldownEligible and S.timerSpell(sid)
    local stacks = stackChoice and stackChoice.myStacks and (cooldownEligible or S.cooldownRule(stackSaved) == stackChoice)
    arrow(main)
    local sub
    local function open()
        if not current() then return end
        if menu._openSub and menu._openSub ~= sub then menu._openSub:Hide() end
        if not sub then
            local width = extended and 224 or paired and 212 or 188
            local count = personalOnly and 1 or unit and 2 or 3
            if extended and not extended.others then count = 1 end
            if paired or stacks then count = count + 1 end
            if explain then count = count + extraRows end
            local right = main:GetRight()
            local left = right and right + width + (priority and 178 or 0) + 4 > UIParent:GetWidth()
            sub = panel(menu, main, priority and 176 or width, priority and 2 or count, left)
            if explain then explain(sub, 4 + (count - extraRows) * H) end
            local activePanel
            local function branch(caption, y, w, rows)
                local row, label = button(sub, y, caption)
                arrow(row)
                local child = panel(sub, row, w, rows, left)
                child:Hide()
                local function reveal()
                    if not current() or menu._openSub ~= sub or not sub:IsShown() then return end
                    if activePanel then activePanel:Hide() end
                    activePanel = child
                    child:Show()
                    label:SetTextColor(1,1,1,1)
                end
                child:SetScript("OnHide", function()
                    label:SetTextColor(E.TEXT_DIM_R or .7, E.TEXT_DIM_G or .7, E.TEXT_DIM_B or .7, E.TEXT_DIM_A or .85)
                end)
                row:SetScript("OnEnter", reveal)
                row:SetScript("OnClick", reveal)
                return child
            end
            local sources = sub
            local timers
            if priority then
                sources = branch("Aura Tracking", 4, width, count)
                timers = branch("Timer Priority", 4 + H, 180, 3)
                -- The stock picker checks this before dismissing on mouse-down.
                sub._anyDropdownHovered = function()
                    return activePanel and activePanel:IsShown() and activePanel:IsMouseOver()
                end
                sub:SetScript("OnHide", function()
                    if activePanel then activePanel:Hide(); activePanel = nil end
                end)
            end
            local offset = 4
            local function available(page)
                return current() and menu._openSub == sub and sub:IsShown() and page:IsShown()
            end
            local function canEdit(page)
                if not available(page) then return false end
                if not inferred then return true end
                local ok, fresh = pcall(cooldownCatalogueID, spell)
                return ok and fresh == cd
            end
            local selections = {}
            local function radio(page, caption, selected)
                local row, label = button(page, offset, caption, selected)
                offset = offset + H
                local dot = row:CreateTexture(nil, "ARTWORK")
                dot:SetSize(6,6)
                dot:SetPoint("RIGHT", row, "RIGHT", -10, 0)
                dot:SetColorTexture(r,g,b,1)
                local function paint(on)
                    dot:SetShown(on)
                    if on then label:SetTextColor(r,g,b,1)
                    else label:SetTextColor(E.TEXT_DIM_R or .7, E.TEXT_DIM_G or .7, E.TEXT_DIM_B or .7, E.TEXT_DIM_A or .85) end
                end
                paint(selected)
                if selected then selections[page] = paint end
                local function selectRow()
                    if selections[page] then selections[page](false) end
                    selections[page] = paint
                    paint(true)
                end
                return row, selectRow
            end
            local function option(caption, choice)
                local chosen = not personalOnly and activeChoice == choice
                    and not (cooldown and saved and choice == nil)
                local row, selectRow = radio(sources, caption, chosen)
                if choice == "equivalent" and E.ShowWidgetTooltip and E.HideWidgetTooltip then
                    local hint = S.equivalentHint(sid)
                    if hint then
                        row:SetScript("OnEnter", function(self) E.ShowWidgetTooltip(self, hint) end)
                        row:SetScript("OnLeave", E.HideWidgetTooltip)
                    end
                end
                row:SetScript("OnClick", function()
                    if not current() or (cooldown and not available(sources)) then return end
                    if InCombatLockdown() then S.say("Change tracking out of combat.", "warning"); return end
                    if not personalOnly and activeChoice == choice and not (cooldown and saved and choice == nil) then return end
                    if cooldown then
                        if inferred then
                            local ok, fresh = pcall(cooldownCatalogueID, spell)
                            if not ok or fresh ~= cd then
                                S.say("Could not confirm the tracked spell. Reopen its menu.", "warning")
                                return
                            end
                        end
                        if S.chooseCooldown(cd, sid, choice ~= nil, key) then
                            saved, activeChoice = S.cooldownIcons[cd], choice
                            selectRow()
                        end
                        return
                    end
                    -- The catalogue can change while the menu stays open.
                    -- Recheck an inferred ID only when saving a selection.
                    if not custom and not valid(previewCD) then
                        local ok, fresh = pcall(catalogueID, sid)
                        if not ok or fresh ~= cd then
                            S.say("Could not confirm the tracked spell. Reopen its menu.", "warning")
                            return
                        end
                    end
                    if S.choose(cd, sid, choice, key) then
                        saved, active, activeChoice = S.savedIcon(cd), S.entries[cd], choice
                        selectRow()
                    end
                end)
            end
            if extended and cooldownEligible then
                local function checkbox(field, caption, hint)
                    local row, label = button(sources, offset, caption, false)
                    offset = offset + H
                    checkboxRow(row, label, saved and saved[field] or false, hint, function(on)
                        if not canEdit(sources) then return end
                        local mine, others = saved and saved.personal or false, saved and saved.others or false
                        if field == "personal" then mine = on else others = on end
                        if not S.chooseExtended(cd, sid, mine, others, key) then return end
                        saved = S.cooldownIcons[cd]
                        return true
                    end)
                end
                checkbox("personal", "Track My Debuffs (Extended)",
                    "Beta. Shows the remaining duration of your debuff on this icon. Timer Priority controls its position.")
                if extended.others then
                    checkbox("others", "Track Other Players' Debuffs",
                        "Beta. Shows the remaining duration of the same debuff from another caster on your enemy target.")
                end
            else
                option((custom or extended) and "CDM Default" or "My Casts Only", nil)
                if not personalOnly and unit then
                    option("Any Caster", unit)
                elseif not personalOnly then
                    option("Any Caster (Target)", "target")
                    option("Any Caster (Player)", "player")
                end
                if paired then option(S.groupLabel(sid), "equivalent") end
            end
            if stacks then
                local row, label = button(sources, offset, "Show Stacks")
                local selected = S.cooldownRule(stackSaved) == stackChoice
                checkboxRow(row, label, selected,
                    "Show the target debuff stack count at the bottom right. Follows My Casts Only or Any Caster, even with Duration Text off.",
                    function(on)
                        if canEdit(sources) and S.chooseStacks(cd, sid, on, key) then
                            stackSaved = S.stackIcons[cd]
                            return true
                        end
                    end)
            elseif priority then
                offset = 4
                local function mode(caption, value, hint)
                    local selected = (S.timerPriorities[priority] or "separate") == value
                    local row, selectRow = radio(timers, caption, selected)
                    if E.ShowWidgetTooltip and E.HideWidgetTooltip then
                        row:SetScript("OnEnter", function(self) E.ShowWidgetTooltip(self, hint) end)
                        row:SetScript("OnLeave", E.HideWidgetTooltip)
                    end
                    row:SetScript("OnClick", function()
                        if canEdit(timers) and S.choosePriority(cd, sid, value, key) then selectRow() end
                    end)
                end
                mode("Separate Timers", "separate", "Keep the tracked debuff in the upper left. CDM keeps its normal countdown.")
                mode("Cooldown Priority", "cooldown", "Move the tracked debuff to the main timer position when the spell is ready.")
                mode("Debuff Priority", "debuff", "Show the tracked debuff in the main position and the spell cooldown in the upper left. Restricted data uses Separate Timers.")
            end
        end
        menu._openSub = sub
        sub:Show()
    end
    main:SetScript("OnEnter", open)
    main:SetScript("OnClick", open)
    menu:SetHeight(height + H)
end

-- CDM reuses one add-glow list for every bar. Only place blockers on a
-- CDM preview with a live replacement. Restore rows before any reuse.
local blockers = {}
local function resetList()
    for row, cover in pairs(blockers) do
        if cover.reason then
            cover:Hide()
            row:SetAlpha(cover.previous)
            cover.reason = nil
        end
    end
end

local function block(row, reason)
    local cover = blockers[row]
    if not cover then
        cover = CreateFrame("Frame", nil, row)
        cover:SetAllPoints(row)
        cover:EnableMouse(true)
        cover:SetScript("OnEnter", function(f)
            GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
            GameTooltip:SetText(f.reason, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        cover:SetScript("OnLeave", function(f)
            if GameTooltip:IsOwned(f) then GameTooltip:Hide() end
        end)
        blockers[row] = cover
    end
    cover.previous, cover.reason = row:GetAlpha(), reason
    cover:SetFrameLevel(row:GetFrameLevel()+3)
    row:SetAlpha(.35)
    cover:Show()
end

local function restrictList(menu, key, opts)
    local o = S.glowOwner(key)
    if not o then return end
    local scroll = menu:GetChildren()
    local inner = scroll and scroll.GetScrollChild and scroll:GetScrollChild()
    if not inner then return end
    for _, row in ipairs({inner:GetChildren()}) do
        local sp = row.sp
        -- Existing choices must remain removable, even if unsupported.
        if sp and row.lbl and row:IsShown() and not opts.isChecked(sp.spellID) then
            local why = S.glowLimit(o, sp.spellID, sp.usable and "USABLE" or "ACTIVE")
            if why then block(row, why) end
        end
    end
end

-- Scope the disabled-value tooltip to this one row build. The shared
-- widget factory, its dropdown lists and the profile stay untouched.
local function whenWidgets(W, entry)
    local o = S.glowOwner(entry)
    if not o then return W end
    local proxy = setmetatable({}, {__index=W})
    function proxy:DualRow(parent, y, left, right)
        if left and left.type == "dropdown" then
            local old = left.disabledValues
            left.disabledValues = function(mode)
                if old then
                    local reason = old(mode)
                    if reason then return reason end
                end
                local current = S.glowOwner(entry)
                if current then return S.glowLimit(current, entry.spellID, mode) end
            end
        end
        return W:DualRow(parent, y, left, right)
    end
    return proxy
end

local listHooked, whenHooked
local function installGlowMenu()
    if not listHooked and type(ns.ShowBarGlowBuffMenu) == "function" then
        local original = ns.ShowBarGlowBuffMenu
        ns.ShowBarGlowBuffMenu = function(anchor, opts, ...)
            resetList()
            local key = anchor and anchor._assignKey
            if S.failed or not (key and opts and opts.usableItem and S.glowOwner(key)) then
                return original(anchor, opts, ...)
            end
            local menu
            local function refresh()
                resetList()
                if menu and not S.failed and not pcall(restrictList, menu, key, opts) then resetList() end
            end
            local options = opts
            if opts.onClick then
                options = setmetatable({}, {__index=opts})
                function options.onClick(sp, refreshChecks)
                    local function refreshRows()
                        refreshChecks()
                        -- The list stays open after removing a previously saved choice.
                        if menu and menu:IsShown() then refresh() end
                    end
                    return opts.onClick(sp, refreshRows)
                end
            end
            menu = original(anchor, options, ...)
            refresh()
            return menu
        end
        listHooked = true
    end
    if not whenHooked and type(ns.BuildBarGlowWhenRow) == "function" then
        local original = ns.BuildBarGlowWhenRow
        ns.BuildBarGlowWhenRow = function(W, parent, y, entry, ...)
            local ok, widgets = pcall(whenWidgets, W, entry)
            return original(ok and widgets or W, parent, y, entry, ...)
        end
        whenHooked = true
    end
end

local hooked
local loader = CreateFrame("Frame")
function S.installMenu()
    if not S.ready or S.failed then return end
    if S.installBarMenu then S.installBarMenu() end
    installGlowMenu()
    if hooked then return end
    if type(ns.CDMO_ShowSpellPicker) ~= "function" then
        if C_AddOns.IsAddOnLoaded("EllesmereUIOptions") then
            S.menu = "Picker unavailable. Check EllesmereUI Options compatibility."
        end
        return
    end
    hooksecurefunc(ns, "CDMO_ShowSpellPicker", function(...)
        local ok, err = pcall(extend, ...)
        if not ok then
            S.menu = "Menu integration error. " .. (type(err) == "string" and not secret(err) and err or "Check Options.")
            S.say(S.menu, "error")
        end
    end)
    hooked = true
    S.menu = "Shared Debuffs menu loaded."
    loader:UnregisterAllEvents()
end
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, addon)
    if addon == "EllesmereUIOptions" then S.installMenu() end
end)
