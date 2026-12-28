if EUI_CLIENT_BLOCKED then return end
local _, S = ...
if S.failed then return end
local E, ns, AK = EllesmereUI, S.ns, S.AK
local secret, valid, eligible = E.IsSecret, S.valid, S.eligible
local number, watch, enemyTarget = S.readableNumber, S.watch, S.enemy
local cooldownDrivers, activeCooldownDrivers = {}, {}

-- A native cooldown item uses one widget for personal auras, GCD and
-- recharge. The independent duration follows the selected spell when CDM
-- recycles the item or moves it to another bar.
local function settingsBar(fc, key)
    local source, destination = fc.barKey, fc._overflowLayoutBar
    if secret(source) or secret(destination) then return end
    if destination then
        if destination == key and type(source) == "string" then return source end
    elseif not source or source == key then
        return key
    end
end

local function findCooldownIcon(rule)
    local found, foundBar, foundKey, foundSource
    for key, icons in pairs(ns.cdmBarIcons) do
        local bd, bar = ns.barDataByKey[key], ns.cdmBarFrames[key]
        if bar and eligible(bd) and bd.barType ~= "buffs" then
            for _, icon in ipairs(icons) do
                local cd, viewer = icon.cooldownID, icon.viewerFrame
                local selection, selectedRule
                if valid(cd) then
                    if rule.stacks then
                        selection, selectedRule = S.stackIcons[cd], S.stackRule(cd)
                    else
                        selection = S.cooldownIcons[cd]
                        selectedRule = S.cooldownRule(selection)
                    end
                end
                local sid = type(selection) == "table" and selection.sid or selection
                local fc = ns._ecmeFC[icon]
                if selectedRule == rule and not secret(viewer) and viewer
                    and (viewer == EssentialCooldownViewer or viewer == UtilityCooldownViewer)
                    and not icon._isPlaceholderFrame and fc and not fc.isHostedBuff and not fc.replacesCd then
                    -- The source owns the spell. Only placement and bar visibility move.
                    local source = settingsBar(fc, key)
                    local matches
                    if source and rule.viewer then
                        matches = valid(fc.spellID) and S.extendedEligible(cd, sid, source, fc.spellID)
                    elseif source then
                        matches = S.cooldownSpell(fc.spellID) == rule.spell and S.cooldownIconEligible(cd, sid, source)
                    end
                    if matches then
                        if found then return end
                        found, foundBar, foundKey, foundSource = icon, bar, key, source
                    end
                end
            end
        end
    end
    return found, foundBar, foundKey, foundSource
end

-- Capture GCD state during the event. The viewer can still report a
-- finishing GCD as a spell cooldown on the following layout frame.
local function readCooldown(sid)
    local info = C_Spell.GetSpellCooldown(sid)
    if secret(info) or not info or secret(info.isActive) then return end
    if info.isActive == false then return false end
    if info.isActive ~= true or secret(info.isOnGCD) or type(info.isOnGCD) ~= "boolean" then return end
    return not info.isOnGCD
end

local function corner(text, parent)
    text:ClearAllPoints()
    text:SetPoint("TOPLEFT", parent, "TOPLEFT", 1, -1)
    text:SetJustifyH("LEFT")
    E.ApplyIconTextFont(text, E.GetFontPath("cdm"), 10, "cdm")
    text:SetTextColor(1, 1, 1, 1)
end

-- Use AuraKit's bare-seconds formatter (the same default as CDM's aura
-- icons), rather than the engine's default "26 s" duration text.
-- Formatting stays engine-side; Lua never inspects the remaining time.
local function bindDuration(button, label)
    local opts = {}
    if AK.GetDurationFormatter and AK.BuildDurationTextOpts then
        local ok, formatted = pcall(function()
            local formatter = AK.GetDurationFormatter(false)
            if formatter then return AK.BuildDurationTextOpts(formatter) end
        end)
        if ok and formatted then opts = formatted end
    end
    return AK.SetDurationTextSafe(button, label, opts)
end

-- The aura button subtree can be forbidden once its initializer returns.
-- Use a separate fixed main slot and independent ordinary cooldown art.
local function mainStyle(icon, bd, ss)
    local scale = 1
    if icon.GetScale then scale = icon:GetScale() end
    if not number(scale) or scale < .01 then return end
    ss = ss or bd
    local size = ss.cooldownFontSize or bd.cooldownFontSize or 12
    local pos = ss.cooldownTextPosition or bd.cooldownTextPosition or "center"
    local x, y = ss.cooldownTextX or bd.cooldownTextX or 0, ss.cooldownTextY or bd.cooldownTextY or 0
    local r, g, b = ss.cooldownTextR or bd.cooldownTextR or 1,
        ss.cooldownTextG or bd.cooldownTextG or 1, ss.cooldownTextB or bd.cooldownTextB or 1
    if not number(size) or size <= 0 or secret(pos) or type(pos) ~= "string"
        or not number(x) or not number(y) or not number(r) or not number(g) or not number(b) then return end
    return {size=size/scale, pos=pos, x=x, y=y, r=r, g=g, b=b}
end

local function styleMain(text, button, style)
    if ns.AnchorCooldownText then
        ns.AnchorCooldownText(text, button, style.pos, style.x, style.y)
    elseif style.pos == "center" then
        text:ClearAllPoints()
        text:SetPoint("CENTER", button, "CENTER", style.x, style.y)
        text:SetJustifyH("CENTER")
    else
        error("Cooldown text anchor unavailable")
    end
    E.ApplyIconTextFont(text, E.GetFontPath("cdm"), style.size, "cdm")
    text:SetTextColor(style.r, style.g, style.b, 1)
end

local function styleEqual(a, b)
    return a and b and a.size == b.size and a.pos == b.pos and a.x == b.x and a.y == b.y
        and a.r == b.r and a.g == b.g and a.b == b.b
end

-- CDM owns the countdown widget. Its reanchor and appearance passes
-- both consult this resolver before writing the number visibility.
local requests = {}
local countdownResolver, stockResolver

local function matchesRequest(icon, d)
    local fc, cd = ns._ecmeFC[icon], icon.cooldownID
    if not fc or not valid(cd) or cd ~= d.viewerID or not valid(fc.spellID) or fc.spellID ~= d.sid
        or icon.Cooldown ~= d.widget or secret(icon.viewerFrame) or icon.viewerFrame ~= d.viewer
        or secret(icon.cooldownUseAuraDisplayTime) or icon.cooldownUseAuraDisplayTime
        or secret(icon._isPlaceholderFrame) or icon._isPlaceholderFrame
        or secret(fc.isHostedBuff) or fc.isHostedBuff or secret(fc.replacesCd) or fc.replacesCd then return false end
    return d.active and d.mirrorReady and d.mode == "debuff" and not S.failed
end

local function syncResolver(wanted)
    if not wanted then
        if countdownResolver and ns.CdmShouldHideCountdown == countdownResolver then
            ns.CdmShouldHideCountdown = stockResolver
        end
        countdownResolver, stockResolver = nil, nil
        return
    end
    if countdownResolver or type(ns.CdmShouldHideCountdown) ~= "function" then return end
    local original = ns.CdmShouldHideCountdown
    local function resolve(icon, baseHide)
        local hidden = original(icon, baseHide)
        if secret(icon) then return hidden end
        local d = requests[icon]
        if d and countdownResolver == resolve and ns.CdmShouldHideCountdown == resolve
            and not secret(hidden) and hidden == false then
            local ok, match = pcall(matchesRequest, icon, d)
            if ok and match then
                d.applied = true
                return true
            end
        end
        return hidden
    end
    stockResolver, countdownResolver = original, resolve
    ns.CdmShouldHideCountdown = resolve
end

local function releaseCountdown(d)
    local icon = d.icon
    if not icon then return end
    if requests[icon] == d then requests[icon] = nil end
    d.icon, d.viewer, d.viewerID, d.widget = nil, nil, nil, nil
    d.pending = nil
    if d.applied then
        d.applied = nil
        ns.QueueReanchor()
    end
end

local function countdownHidden(d, icon)
    local widget = icon.Cooldown
    if not widget or d.blockedWidget == widget or not widget.GetHideCountdownNumbers then return false end
    local ok, hidden = pcall(widget.GetHideCountdownNumbers, widget)
    if not ok or secret(hidden) or type(hidden) ~= "boolean" then
        -- Do not alternate hide/restore if only the hidden state is restricted.
        d.blockedWidget = widget
        return false
    end
    if d.icon and (d.icon ~= icon or d.widget ~= widget or d.viewerID ~= icon.cooldownID
        or d.viewer ~= icon.viewerFrame) then releaseCountdown(d) end
    if countdownResolver and ns.CdmShouldHideCountdown == countdownResolver then
        if not d.icon then
            d.icon, d.widget = icon, widget
            d.viewerID, d.viewer = icon.cooldownID, icon.viewerFrame
            requests[icon] = d
        end
        if hidden then
            d.pending = nil
        elseif not d.pending then
            d.pending = true
            ns.QueueReanchor()
        end
        -- Wait for the stock placement callback. A repaint can arrive
        -- several frames later, or be deferred during a spec swap.
        d.keepRequest = true
    end
    return hidden
end

local function newCooldownDriver(rule)
    local driver = CreateFrame("Frame")
    local proxy = CreateFrame("Frame", nil, UIParent)
    proxy:EnableMouse(false)
    proxy:SetAlpha(0)
    proxy:SetSize(1, 1)
    proxy:SetPoint("CENTER", UIParent, "CENTER")
    local watchedBars = setmetatable({}, {__mode="k"})
    local function moved()
        if activeCooldownDrivers[rule] then driver:Show() end
    end
    local timerState, builds, moves = "off", 0, 0
    local container, scale, dirty, failed, parked, bound
    local lastIcon, lastBar
    local display = {}
    local function preparePriority(style)
        if display.mainContainer or display.mainFailed or InCombatLockdown() or not style then return end
        display.mainFailed = true
        local host = CreateFrame("Frame", nil, UIParent)
        host:EnableMouse(false)
        host:SetAlpha(0)
        host:SetSize(1, 1)
        host:SetPoint("CENTER", UIParent, "CENTER")
        display.host = host

        -- Alpha-zero independent cooldown widgets still tick. Forever
        -- does not always send SPELL_UPDATE_COOLDOWN at natural expiry.
        local mirror = CreateFrame("Cooldown", nil, host, "CooldownFrameTemplate")
        mirror.noCooldownCount = true
        mirror:EnableMouse(false)
        mirror:SetAllPoints(host)
        mirror:SetDrawSwipe(false)
        mirror:SetDrawEdge(false)
        mirror:SetDrawBling(false)
        mirror:SetHideCountdownNumbers(false)
        mirror:SetAlpha(0)
        mirror:SetScript("OnCooldownDone", function()
            if not display.arming and display.sid and display.active and display.mirrorArmed then
                display.active, display.mirrorReady, display.mirrorArmed = false, false, false
                driver:Show()
            end
        end)
        display.mirror = mirror
        local styleKey = "SharedDebuffsCDM:cooldownMain" .. rule.style
        AK.styles[styleKey] = {width=1, height=1, noRegions=true, noTooltips=true}
        local filters = {includeSpellIDs=rule.ids, isFromPlayerOrPlayerPet=false}
        if rule.viewer then filters.isFromPlayerOrPlayerPet = rule.owner end
        local mainBound
        local main = assert(AK.CreateContainer(host, "target", {
            point={"CENTER", host, "CENTER"},
            slots={{key="shared", style=styleKey, filter={"HARMFUL"}, candidateFilters=filters,
                extraInit=function(button)
                    button:SetAllPoints(host)
                    button:SetMouseClickEnabled(false)
                    button:SetMouseMotionEnabled(false)
                    local label = button:CreateFontString(nil, "OVERLAY")
                    styleMain(label, button, style)
                    assert(bindDuration(button, label), "Main duration text unavailable")
                    display.mainButton, display.mainLabel = button, label
                    mainBound = true
                end,
            }},
        }))
        assert(mainBound, "Missing priority duration binding")
        display.mainContainer, display.style, display.mainFailed = main, style, false
    end
    local function refreshCooldown()
        display.blockedWidget = nil
        local ok, active = pcall(readCooldown, display.sid)
        if not ok then active = nil end
        display.active, display.mirrorReady, display.mirrorArmed = active, false, false
        local mirror = display.mirror
        if not mirror or not active or not C_Spell.GetSpellCooldownDuration then return end
        display.arming = true
        local success = pcall(function()
            local duration = C_Spell.GetSpellCooldownDuration(display.sid, true)
            if secret(duration) or not duration then return end
            mirror:SetCooldownFromDurationObject(duration, true)
            display.mirrorArmed = true
            local text = mirror.GetCountdownFontString and mirror:GetCountdownFontString()
            if not text and mirror.GetRegions then
                for _, region in ipairs({mirror:GetRegions()}) do
                    if region.GetObjectType and region:GetObjectType() == "FontString" then text = region; break end
                end
            end
            if not text then return end
            corner(text, display.host)
            display.mirrorReady = true
        end)
        display.arming = false
        if not success then display.mirrorReady = false end
    end
    local function selectPriority(icon, bd, ss, x, y, w, h, opacity)
        if not display.mode then return false end
        local sid = ns._ecmeFC[icon].spellID
        if not valid(sid) then return false end
        local style = mainStyle(icon, bd, ss)
        local host = display.host
        if not display.mainContainer or not host then return false end
        if display.sid ~= sid then
            display.sid = sid
            refreshCooldown()
        end
        if display.mainParked then
            if InCombatLockdown() then return false end
            display.mainContainer:SetAuraSlotEnabled("shared", true)
            display.mainParked = false
        end
        if not styleEqual(display.style, style) then
            if not style or InCombatLockdown() or not AK.CanTouchButton
                or not AK.CanTouchButton(display.mainButton) then return false end
            if not pcall(styleMain, display.mainLabel, display.mainButton, style) then return false end
            display.style = style
        end
        if display.active == nil or (display.active and display.mode ~= "debuff") then return false end
        local nativeAura = icon.cooldownUseAuraDisplayTime
        if secret(nativeAura) or nativeAura then return false end
        if display.active and not display.mirrorReady then return false end
        if not InCombatLockdown() and display.hostScale ~= scale then
            host:SetScale(scale)
            display.hostScale = scale
        end
        if (display.hostScale or 1) ~= scale then return false end
        host:ClearAllPoints()
        host:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
        host:SetSize(w, h)
        host:SetFrameStrata(icon:GetFrameStrata())
        host:SetFrameLevel(icon:GetFrameLevel() + 24)
        if display.active and not countdownHidden(display, icon) then return false end
        display.mirror:SetAlpha(display.active and 1 or 0)
        if dirty then display.mainContainer:UpdateAllAuras() end
        host:SetAlpha(opacity)
        return true
    end
    local function bindTimer(button)
        button:SetAllPoints(proxy)
        button:SetMouseClickEnabled(false)
        button:SetMouseMotionEnabled(false)
        local label = button:CreateFontString(nil, "OVERLAY")
        if rule.stacks then
            label:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 2)
            label:SetJustifyH("RIGHT")
            E.ApplyIconTextFont(label, E.GetFontPath("cdm"), 12, "cdm")
            label:SetTextColor(1, 1, 1, 1)
            if AK.SetApplicationCountSafe then AK.SetApplicationCountSafe(button, label)
            else button:SetApplicationCount(label, {}) end
        else
            corner(label, button)
            assert(bindDuration(button, label), "Duration text unavailable")
        end
        bound = true
    end
    local function build()
        -- A partially initialized container must never become visible or
        -- be recreated on each layout pass after a binding failure.
        failed = true
        local style = "SharedDebuffsCDM:cooldown" .. rule.style
        AK.styles[style] = {width=1, height=1, noRegions=true, noTooltips=true}
        local filters = {includeSpellIDs=rule.ids, isFromPlayerOrPlayerPet=false}
        -- A nil owner means both sources in one game-selected slot.
        if rule.viewer or rule.stacks then filters.isFromPlayerOrPlayerPet = rule.owner end
        container = assert(AK.CreateContainer(proxy, "target", {
            point={"CENTER", proxy, "CENTER"},
            slots={{
                key="shared", style=style, filter={"HARMFUL"}, extraInit=bindTimer,
                candidateFilters=filters,
            }},
        }))
        assert(bound, "Missing shared cooldown binding")
        builds = builds + 1
        failed, dirty = false, false
    end
    local function place()
        local profile = ns.ECME.db and ns.ECME.db.profile
        if failed then return "timer unavailable, use /reload", "bind_failed" end
        if not (profile and profile.cdmBars and profile.cdmBars.enabled) then return "EUI CDM disabled", "cdm_off" end
        local icon, bar, key, source = findCooldownIcon(rule)
        if not icon then return "waiting for a unique cooldown icon", "no_match" end
        if lastIcon and (lastIcon ~= icon or lastBar ~= bar) then moves = moves + 1 end
        lastIcon, lastBar = icon, bar
        if not watchedBars[bar] then
            watch(bar, moved, watchedBars)
            -- CDM often hides the bar by alpha alone, without OnHide.
            hooksecurefunc(bar, "SetAlpha", moved)
        end
        -- A combat-only bar is hidden during setup. Prepare its single
        -- binding now so the combat reveal only has to move our proxy.
        if not container or parked then
            if InCombatLockdown() then return "waiting for combat to end", "combat_wait" end
            if parked then
                container:SetAuraSlotEnabled("shared", true)
                parked = false
            else
                build()
            end
        end
        if display.mode and not display.mainContainer and not display.mainFailed and not rule.stacks then
            pcall(function()
                local displayBar = ns.barDataByKey[key]
                local settings = ns.ResolveSpellSettings(icon, ns._ecmeFC[icon].spellID, false, source)
                preparePriority(mainStyle(icon, displayBar, settings))
            end)
        end
        local shown = bar:IsVisible()
        local opacity = bar:GetAlpha()
        if secret(shown) or not shown or bar._visHidden or not number(opacity) or opacity <= 0 then
            return "hidden bar", "bar_hidden"
        end
        if icon.IsForbidden and icon:IsForbidden() then return "restricted icon", "restricted" end
        local visible = icon:IsVisible()
        if secret(visible) or not visible then return "hidden icon", "icon_hidden" end
        local alpha = icon:GetAlpha()
        if not number(alpha) or alpha <= 0 then return "hidden icon", "icon_hidden" end
        local bd = ns.barDataByKey[key]
        local barAlpha = ns.EffectiveBarAlpha(bd)
        if not number(barAlpha) or barAlpha <= 0 then return "hidden bar", "bar_hidden" end
        local ss = ns.ResolveSpellSettings(icon, ns._ecmeFC[icon].spellID, false, source)
        local show = ss and ss.showCooldownText
        if not secret(show) and show == nil then show = bd.showCooldownText end
        if secret(show) then return "restricted duration setting", "restricted" end
        if not rule.stacks and display.mode ~= "debuff" and show == false then
            return "duration text hidden", "text_hidden"
        end
        if not enemyTarget() then return "waiting for an enemy target", "no_enemy" end
        local x, y, w, h, actual = S.proxyRect(icon, proxy, scale)
        if not x then return "waiting for position", "no_position" end
        scale = actual
        proxy:ClearAllPoints()
        proxy:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
        proxy:SetSize(w, h)
        proxy:SetFrameStrata(icon:GetFrameStrata())
        proxy:SetFrameLevel(icon:GetFrameLevel() + 14)
        local opacity = math.min(alpha, barAlpha)
        if dirty then container:UpdateAllAuras() end
        local main = false
        if display.mode and not rule.stacks then
            local ok, result = pcall(selectPriority, icon, bd, ss, x, y, w, h, opacity)
            if not ok then display.keepRequest = false end
            main = ok and result == true
            if not main and display.host then display.host:SetAlpha(0) end
        end
        dirty = false
        proxy:SetAlpha(main and 0 or opacity)
        local note = ""
        if display.mode and not main and not (display.mode == "cooldown" and display.active == true) then
            note = " (separate fallback)"
        end
        return (rule.stacks and "stacks ready on " or "timer ready on ") .. S.barName(key) .. note, "ready"
    end
    driver:SetScript("OnUpdate", function(self)
        self:Hide()
        proxy:SetAlpha(0)
        if display.host then display.host:SetAlpha(0) end
        local oldBuilds, oldMoves = builds, moves
        display.keepRequest = false
        local ok, status, state = pcall(place)
        if not ok or not display.keepRequest then releaseCountdown(display) end
        if not ok then
            S.recordError("Cooldown timer", status)
            status = "timer unavailable"
            state = failed and "bind_failed" or "placement_failed"
        end
        S.cooldownStatus[rule] = status
        if timerState ~= state or builds ~= oldBuilds or moves ~= oldMoves then
            timerState = state
            if not rule.stacks and rule.spell == 7386 then S.trace("sunder_change") end
        end
    end)
    driver:SetScript("OnEvent", function(self, event)
        if event == "SPELL_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_CHARGES" then
            if display.mode and display.sid then
                local previous = display.active
                refreshCooldown()
                if previous ~= display.active or display.active and display.mode == "debuff" then self:Show() end
            end
            return
        end
        display.sid = nil
        proxy:SetAlpha(0)
        if display.host then display.host:SetAlpha(0) end
        dirty = true
        self:Show()
    end)
    function driver:setPriority(mode)
        if display.mode == mode then return end
        releaseCountdown(display)
        display.mode, display.sid = mode, nil
        if mode then
            self:RegisterEvent("SPELL_UPDATE_COOLDOWN")
            self:RegisterEvent("SPELL_UPDATE_CHARGES")
        elseif self.UnregisterEvent then
            if display.host then display.host:SetAlpha(0) end
            if display.mainContainer then
                display.mainParked = true
                pcall(display.mainContainer.SetAuraSlotEnabled, display.mainContainer, "shared", false)
            end
            self:UnregisterEvent("SPELL_UPDATE_COOLDOWN")
            self:UnregisterEvent("SPELL_UPDATE_CHARGES")
        end
    end
    function driver:stop()
        releaseCountdown(display)
        display.mode, display.sid = nil, nil
        if display.host then display.host:SetAlpha(0) end
        if display.mainContainer then
            display.mainParked = true
            pcall(display.mainContainer.SetAuraSlotEnabled, display.mainContainer, "shared", false)
        end
        self:Hide()
        self:UnregisterAllEvents()
        proxy:SetAlpha(0)
        S.cooldownStatus[rule] = nil
        lastIcon, lastBar, timerState = nil, nil, "off"
        if not rule.stacks and rule.spell == 7386 then S.trace("sunder_change") end
        dirty = true
        if container and container.SetAuraSlotEnabled then
            parked = true
            pcall(container.SetAuraSlotEnabled, container, "shared", false)
        end
    end
    function driver:diagnostic()
        return timerState, builds, moves
    end
    function driver:start()
        if rule.viewer then
            self:RegisterEvent("COOLDOWN_VIEWER_DATA_LOADED")
            self:RegisterEvent("COOLDOWN_VIEWER_TABLE_HOTFIXED")
            self:RegisterEvent("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED")
            self:RegisterEvent("SPELLS_CHANGED")
        end
        self:RegisterEvent("PLAYER_TARGET_CHANGED")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("PLAYER_REGEN_DISABLED")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        self:RegisterEvent("UI_SCALE_CHANGED")
        self:RegisterUnitEvent("UNIT_FLAGS", "target", "player")
        self:RegisterUnitEvent("UNIT_FACTION", "target", "player")
        self:Show()
    end
    return driver
end

-- Keep the Sunder status contract used by Diagnostics 0.1.0d.
function SharedDebuffsCooldownDiagnostic()
    local driver = cooldownDrivers[S.cooldownRule(7386)]
    if driver then return driver:diagnostic() end
    return "off", 0, 0
end

function S.syncCooldown()
    local wanted = {}
    if not S.failed then
        for cd in pairs(S.stackIcons) do
            local rule = S.stackRule(cd)
            if rule then wanted[rule] = true end
        end
        for _, selection in pairs(S.cooldownIcons) do
            local rule = S.cooldownRule(selection)
            if rule then wanted[rule] = true end
        end
    end
    for rule, driver in pairs(activeCooldownDrivers) do
        if not wanted[rule] then
            activeCooldownDrivers[rule] = nil
            driver:stop()
        end
    end
    local needsResolver = false
    for rule in pairs(wanted) do
        local driver = activeCooldownDrivers[rule]
        if driver then
            driver:Show()
        else
            driver = cooldownDrivers[rule] or newCooldownDriver(rule)
            cooldownDrivers[rule], activeCooldownDrivers[rule] = driver, driver
            driver:start()
        end
        if not rule.stacks then
            local mode = S.timerPriorities[rule.spell]
            driver:setPriority(mode)
            if mode == "debuff" then needsResolver = true end
        end
    end
    syncResolver(needsResolver)
    return next(activeCooldownDrivers) ~= nil
end

function S.scheduleCooldowns()
    for _, driver in pairs(activeCooldownDrivers) do driver:Show() end
end
