if EUI_CLIENT_BLOCKED then return end
-- The CDM options module loads on demand. Its settings picker is pooled
-- and rebuilt each time. Append one pooled row to that build only.
local _, S = ...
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
                if found and found ~= item.cdID then return end
                found = item.cdID
            end
        end
    end
    return found
end

local function cooldownCatalogueID(spell)
    local found
    local function collect(entries)
        for _, item in ipairs(entries or {}) do
            if S.cooldownSpell(item.sid) == spell then
                if not valid(item.cdID) or (found and found ~= item.cdID) then return false end
                found = item.cdID
            end
        end
        return true
    end
    if ns.EnumerateCDMViewerSpells and not collect(ns.EnumerateCDMViewerSpells(false)) then return end
    if ns.EnumerateCDMSettingsCatalog and not collect(ns.EnumerateCDMSettingsCatalog(ns.CDM_ICON_CD_CATS)) then return end
    return found
end

local function extend(anchor, key, index, _, __, settingsOnly)
    if not settingsOnly or not anchor or not index or not S.ready or S.failed or S.barEditBlock()
        or secret(key) or type(key) ~= "string" then return end
    local env = ns._CDMO_OptEnv
    local menu = env and env.optState and env.optState._spellPickerMenu
    if not menu or not menu:IsShown() or menu._anchorFrame ~= anchor then return end
    local bd = ns.barDataByKey[key]
    if not S.eligible(bd) then return end
    local hosted = anchor._previewHostedBuff
    if secret(hosted) then return end
    local cooldown = bd.barType ~= "buffs" and not hosted
    local sid = anchor._previewSpellID
    if not valid(sid) or not spellPreview(anchor) then return end
    local previewCD = anchor._previewCdID
    if secret(previewCD) then return end
    local custom, cd, unit, info, saved, active, spell
    local inferred = cooldown and previewCD == nil
    if cooldown then
        spell = S.cooldownSpell(sid)
        if not spell then return end
        -- Plain cooldown previews carry only the spell ID on CDM 10.2.3.
        cd, unit = previewCD, "target"
        if inferred then cd = cooldownCatalogueID(spell) end
        if not S.cooldownIconEligible(cd, sid, key) then return end
        saved = S.cooldownIcons[cd]
        local rule = S.cooldownRule(saved)
        if rule and rule.spell == spell then active = rule end
    else
        local data = ns.GetBarSpellData(key)
        if data and data.spellDurations and (data.spellDurations[sid] or 0) > 0 then return end
        custom = data and data.customSpellIDs and data.customSpellIDs[sid]
        if custom then
            -- No viewer metadata. Let the player choose the aura's unit explicitly.
            if bd.barType ~= "buffs" or valid(previewCD) or not S.isCustomAura(data, sid) then return end
            cd = "s" .. sid
        else
            cd = valid(previewCD) and previewCD or catalogueID(sid)
            if not valid(cd) then return end
            info = S.info(cd)
            unit = S.unitOf(info, sid)
        end
        saved, active = S.savedIcon(cd), S.entries[cd]
    end
    local native = S.needsNativeTimer(info, sid)
    if native and not saved then return end
    local member = not native and (not cooldown or S.cooldownEquivalents(spell)) and S.pairMember(sid)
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
        return row
    end
    local activeChoice
    if active then activeChoice = active.equivalent and "equivalent" or (cooldown and unit or active.unit) end
    -- EUI can dress the same button for another spell while this menu is open.
    local function current()
        if S.failed or not menu:IsShown() or menu._anchorFrame ~= anchor
            or (generation and generation(anchor) ~= anchorGen)
            or not valid(anchor._previewSpellID) or anchor._previewSpellID ~= sid
            or secret(anchor._previewCdID) or anchor._previewCdID ~= previewCD then return false end
        if cooldown then
            local selection, hostedNow = S.cooldownIcons[cd], anchor._previewHostedBuff
            return env.optState._spellPickerMenu == menu and not secret(hostedNow) and not hostedNow and spellPreview(anchor)
                and selection == saved
        end
        return S.entries[cd] == active and S.savedIcon(cd) == saved
    end
    local main = button(menu, height - 4, "Track Aura From", not not active)
    local arrow = main:CreateTexture(nil, "ARTWORK")
    arrow:SetSize(10,10)
    arrow:SetPoint("RIGHT", main, "RIGHT", -8, 0)
    arrow:SetTexture("Interface\\AddOns\\EllesmereUI\\media\\icons\\right-arrow.png")
    arrow:SetAlpha(.7)
    local sub
    local function open()
        if not current() then return end
        if menu._openSub and menu._openSub ~= sub then menu._openSub:Hide() end
        if not sub then
            sub = make("Frame", nil, menu)
            sub:SetFrameStrata("FULLSCREEN_DIALOG")
            sub:SetFrameLevel(menu:GetFrameLevel() + 5)
            sub:SetClampedToScreen(true)
            sub:EnableMouse(true)
            local width = paired and 212 or 188
            sub:SetSize(width, ((native and 1 or unit and 2 or 3) + (paired and 1 or 0)) * H + 8)
            local right = main:GetRight()
            if right and right + width + 4 > UIParent:GetWidth() then
                sub:SetPoint("TOPRIGHT", main, "TOPLEFT", -2, 0)
            else
                sub:SetPoint("TOPLEFT", main, "TOPRIGHT", 2, 0)
            end
            local bg = sub:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints()
            bg:SetColorTexture(E.DD_BG_R or .075, E.DD_BG_G or .113, E.DD_BG_B or .141, E.DD_BG_HA or .98)
            if E.MakeRoundedBorder then E.MakeRoundedBorder(sub,1,1,1,E.DD_BRD_A or .2,bg,nil,true) end
            local offset = 4
            local function option(caption, choice)
                local chosen = not native and activeChoice == choice
                local row = button(sub, offset, caption, chosen)
                offset = offset + H
                if choice == "equivalent" and E.ShowWidgetTooltip and E.HideWidgetTooltip then
                    local hint = S.equivalentHint(sid)
                    if hint then
                        row:SetScript("OnEnter", function(self) E.ShowWidgetTooltip(self, hint) end)
                        row:SetScript("OnLeave", E.HideWidgetTooltip)
                    end
                end
                if chosen then
                    local dot = row:CreateTexture(nil, "ARTWORK")
                    dot:SetSize(6,6)
                    dot:SetPoint("RIGHT",row,"RIGHT",-10,0)
                    dot:SetColorTexture(r,g,b,1)
                end
                row:SetScript("OnClick", function()
                    if not current() or (cooldown and (menu._openSub ~= sub or not sub:IsShown())) then return end
                    menu:Hide()
                    if InCombatLockdown() then S.say("Change tracking out of combat."); return end
                    if chosen then return end
                    if cooldown then
                        if inferred then
                            local ok, fresh = pcall(cooldownCatalogueID, spell)
                            if not ok or fresh ~= cd then
                                S.say("Could not confirm the tracked spell. Reopen its menu.")
                                return
                            end
                        end
                        S.chooseCooldown(cd, sid, choice ~= nil, key, choice == "equivalent")
                        return
                    end
                    -- The catalogue can change while the menu stays open.
                    -- Recheck an inferred ID only when saving a selection.
                    if not custom and not valid(previewCD) then
                        local ok, fresh = pcall(catalogueID, sid)
                        if not ok or fresh ~= cd then
                            S.say("Could not confirm the tracked spell. Reopen its menu.")
                            return
                        end
                    end
                    S.choose(cd, sid, choice, key)
                end)
            end
            option(custom and "CDM Default" or "My Casts Only", nil)
            if not native and unit then
                option("Any Caster", unit)
            elseif not native then
                option("Any Caster (Target)", "target")
                option("Any Caster (Player)", "player")
            end
            if paired then option(S.equivalentLabel, "equivalent") end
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
            S.say(S.menu)
        end
    end)
    hooked = true
    S.menu = "Track Aura From menu loaded."
    loader:UnregisterAllEvents()
end
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(_, _, addon)
    if addon == "EllesmereUIOptions" then S.installMenu() end
end)
