if EUI_CLIENT_BLOCKED then return end
local _, S = ...
if S.failed then return end
local E, ns, AC, AK = EllesmereUI, S.ns, S.AC, S.AK
local secret, valid, eligible = E.IsSecret, S.valid, S.eligible
local _, class = UnitClass("player")
local events = CreateFrame("Frame")
local afterCombat = E.NewCombatQueue(CreateFrame("Frame"))
S.afterCombat = afterCombat
local running, installed, wrapper = false
local watched = setmetatable({}, { __mode = "k" })
local views = {}
local cooldownDrivers, activeCooldownDrivers = {}, {}
local function schedule()
    if running then events:Show() end
end
events:Hide()

local function number(x)
    return not secret(x) and type(x) == "number" and x == x
end

-- Only use readable geometry. The proxy stays independent of
-- the engine's layout tree and keeps its current scale during combat.
function S.proxyRect(frame, proxy, scale)
    local ok, x, y, w, h = pcall(frame.GetRect, frame)
    if not ok or not number(x) or not number(y) or not number(w) or not number(h)
        or w <= 0 or h <= 0 then return end
    local fs, us = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
    if not number(fs) or not number(us) or fs <= 0 or us <= 0 then return end
    local wanted = fs / us
    scale = scale or 1
    if wanted ~= scale then
        if InCombatLockdown() then
            afterCombat.Defer("scale", schedule)
        else
            proxy:SetScale(wanted)
            scale = wanted
        end
    end
    local k = wanted / scale
    return x * k, y * k, w * k, h * k, scale
end

-- EUI's Unit Frames parks spell-ID-only harmful groups on assistable
-- targets: WoW may ignore the ID filter there. Fail closed on unknowns.
local function checkTarget()
    local present = UnitExists("target")
    if secret(present) or not present then return false end
    local friendly = UnitCanAssist("player", "target", true, true)
    if secret(friendly) or friendly ~= false then return false end
    local attack = UnitCanAttack("player", "target")
    return not secret(attack) and attack == true
end
local function enemyTarget()
    local ok, hostile = pcall(checkTarget)
    return ok and hostile
end

S.enemy, S.schedule = enemyTarget, schedule
-- CDM caches this public route before it consults the settings resolver.
-- It can be empty during login or a route rebuild.
local function routedBar(rec)
    local routes = ns._cdidRouteMap
    return type(routes) == "table" and routes[rec.cd] or nil
end

-- Only CDM's own placement code decides how to present the original icon.
-- No changes to the profile or to Blizzard frames.
local hideNative = {alwaysShow="missing", missingShowBelow=false}
local reserveSlot = {alwaysShow="on"}
local function nativeMissing(bd, ss)
    return bd.barType == "buffs" and not bd.hidePlaceholderIcon and ss and ss.alwaysShow == "missing"
end

-- CDM applies active visibility using the current display ID, which can
-- differ from the saved rule and the last inactive placeholder.
function S.viewerSettingsID(fc, fallback)
    return fc and valid(fc.resolvedSid) and fc.resolvedSid or fallback
end

local function settings(original, frame, id, key)
    local bd = ns.barDataByKey[key]
    if S.nativeOnly(key) or not valid(id) or not eligible(bd) then return original end
    if BuffIconCooldownViewer and frame.viewerFrame == BuffIconCooldownViewer then
        -- CDM owns both the missing icon and its optional low-time threshold.
        -- Respect the real setting even while leaving a masked row.
        if nativeMissing(bd, original) then return original end
        local cd = frame.cooldownID
        local mask = S.masking[key]
        if mask and valid(cd) and not S.fixed and bd.barType == "buffs" then
            -- CDM retains the contiguous run containing its linked timers.
            if mask ~= true and mask[cd] then return original end
            -- CDM consults this resolver for BOTH its live icons and the
            -- inactive viewer pool. Only shared entries need a placeholder.
            -- This is the public CDM routing flag, never an aura button.
            local ok, shown = pcall(frame.IsShown, frame)
            if ok and not secret(shown) and shown == true then
                if not S.entries[cd] and S.keepNativeTimer(cd, id, frame, bd) then return original end
                if not original then return hideNative end
                return setmetatable({alwaysShow="missing", missingShowBelow=false}, {__index=original})
            end
        end
        if valid(cd) and S.entries[cd] then
            if not original then return reserveSlot end
            if original.alwaysShow ~= "on" then
                return setmetatable({alwaysShow="on"}, {__index=original})
            end
        end
    elseif frame._isPlaceholderFrame and original and original.hostedMissingVis == "hiddenShift" then
        -- CDM hasn't stamped the placeholder ID yet. Don't reserve another
        -- bar's slot just because it has a spell of the same rank family.
        for _, rec in pairs(S.entries) do
            local route = routedBar(rec)
            if not rec.custom and (not route or route == key)
                and ((rec.ids and rec.ids[id]) or S.sameRankFamily(rec.sid, id)) then
                return setmetatable({hostedMissingVis="hidden"}, {__index=original})
            end
        end
    end
    return original
end
local function fail(err)
    if S.failed then return end
    S.failed = "Stopped after integration error. " .. (type(err) == "string" and not secret(err) and err or "Check CDM compatibility.")
    if S.refreshBars then S.refreshBars() end
    S.syncTracking()
    if S.stopFlow then pcall(S.stopFlow) end
    -- A broken view must not prevent cleanup of its peers or CDM's next pass.
    for _, v in pairs(views) do pcall(v.disable) end
    S.say(S.failed)
    ns.QueueReanchor()
end

local function apply(button, data, style)
    -- ApplyExtra caches fonts by path and size only. An outline-only edit
    -- must also reach the two text regions on our AuraKit button.
    if data.sharedOutline ~= style.sharedOutline then
        data.sharedOutline = style.sharedOutline
        data.cdmDurFont, data.cdmStackFont = nil, nil
    end
    AC.ApplyExtra(button, data, style)
    if data.cdmFixedIcon and not style.cdm.fixedIcon then data.cdmFixedIcon:Hide() end
end
-- The standard custom-aura style is bar-wide. This slot is known to be
-- one tracked entry, so layer its icon text overrides onto a read-only view of the bar.
local styleKeys = {
    "borderSize",
    "showCooldownText", "cooldownFontSize", "cooldownTextPosition",
    "cooldownTextR", "cooldownTextG", "cooldownTextB", "cooldownTextX", "cooldownTextY",
    "showChargeStackText", "stackCountSize", "stackCountPosition",
    "stackCountR", "stackCountG", "stackCountB", "stackCountX", "stackCountY",
}
local function styleView(bd, ss)
    local v
    if bd.barType ~= "buffs" then v = {showChargeStackText = true} end
    if ss then
        for _, k in ipairs(styleKeys) do
            if ss[k] ~= nil then
                v = v or {}
                v[k] = ss[k]
            end
        end
        if ss.borderR and ss.borderG and ss.borderB then
            v = v or {}
            v.borderR, v.borderG, v.borderB = ss.borderR, ss.borderG, ss.borderB
            v.borderClassColor, v.borderGradientEnabled = false, false
        end
    end
    if v then return setmetatable(v, {__index=bd}) end
    return bd
end

-- CDM's signature covers the bar settings. BuildStyle also resolves
-- appearance from the current UI theme, pixel scale and gradient end color.
local function styleBase(bd)
    local r, g, b
    if bd.borderGradientEnabled and bd.borderGradientEndMode and E.GradientEndColor then
        r, g, b = E.GradientEndColor(bd.borderGradientEndMode)
    end
    return table.concat({AC.StyleSig(bd), E.GetFontPath("cdm") or "",
        ns.CdmBlizzIcons() and 1 or 0, ns.CdmClassicIcons() and 1 or 0,
        E.PP and E.PP.mult or 1, r or "", g or "", b or "",
        -- The border renderer distinguishes inherited offsets from zero.
        bd.borderTextureOffset or "", bd.borderTextureOffsetY or "",
        bd.borderTextureShiftX or "", bd.borderTextureShiftY or ""}, "|")
end

function S.initIcon(button, data)
    AC.InitExtra(button, data)
    if not data.cdmFixedIcon then
        -- Allow adding a per-spell override without replacing the engine slot.
        data.cdmFixedIcon = button:CreateTexture(nil, "ARTWORK", nil, 1)
        data.cdmFixedIcon:SetAllPoints(data.icon)
        data.cdmFixedIcon:Hide()
    end
end
function S.styleFor(bd, ss, barKey, width, height, stamp, row)
    bd = styleView(bd, ss)
    -- Icons without text/border overrides share a signature for this pass.
    local base
    if row and row.bd == bd then
        base = row.baseStyle or styleBase(bd)
        row.baseStyle = base
    else
        base = styleBase(bd)
    end
    local art = ss and ss.customIcon
    if type(art) ~= "number" or secret(art) or art <= 0 then art = nil end
    local reverse = not (ss and ss.reverseSwipe)
    local mode = ss and ss.cdSwipeColor
    local color = (mode == "class" or bd.borderClassColor) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    local outline = E.GetIconTextOutlineFlag and E.GetIconTextOutlineFlag("cdm")
    local sig = table.concat({barKey, base, bd.iconCropPercent or "", width, height, art or 0, reverse and 1 or 0,
        outline or "", color and color.r or "", color and color.g or "", color and color.b or "",
        mode or "", ss and ss.cdSwipeColorR or 0, ss and ss.cdSwipeColorG or 0, ss and ss.cdSwipeColorB or 0}, "|")
    -- Only reuse a style produced by the current CDM builder.
    if stamp and stamp.signature == sig and stamp.builder == AC.BuildStyle then return end
    local style = AC.BuildStyle(bd, art)
    style.applyExtra = apply
    style.sharedOutline = outline
    style.width, style.height, style.cdm.size = width, height, width
    -- Pooled overlays can be hidden by alpha alone. A tooltip would
    -- re-enable mouse motion over an invisible or displaced icon.
    style.cooldownReverse, style.noTooltips = reverse, true
    local c = style.cdm
    if mode then
        style.hideSwipe = c.onlyNumbers or mode == "none"
        if mode == "custom" then
            c.swipeR, c.swipeG, c.swipeB = ss.cdSwipeColorR or 0, ss.cdSwipeColorG or 0, ss.cdSwipeColorB or 0
        elseif mode == "class" and color then
            c.swipeR, c.swipeG, c.swipeB = color.r, color.g, color.b
        end
    end
    return style, {signature=sig, builder=AC.BuildStyle}
end

-- One reusable view for each selected viewer ID and unit. Parent and
-- position only the addon proxy. Never anchor the bar to the engine slot.
local function newView(key, unit)
    local STYLE = "SharedDebuffsCDM:" .. key
    local appliedIDs, rec, enabled, lastEnemy
    local view = {unit=unit, filter={unit == "target" and "HARMFUL" or "HELPFUL"}}
    local proxy = CreateFrame("Frame", nil, UIParent)
    proxy:EnableMouse(false)
    proxy:SetSize(1, 1)
    proxy:SetPoint("CENTER", UIParent, "CENTER")
    proxy:SetAlpha(0)

    local container, host, barKey, stamp, scale, lastX, lastY, lastW, lastH
    local function init(button, data)
        S.initIcon(button, data)
        button:SetAllPoints(proxy)
    end
    local function paint(bd, width, height)
        local ss = S.resolve(host, host._phSpellID, ns.GetBarSpellData(barKey), barKey)
        if container and appliedIDs ~= rec.candidateSig then
            -- A refresh can fail after the setter has changed the filters.
            appliedIDs = nil
            container:SetAuraSlotCandidateFilters("shared", {includeSpellIDs=rec.candidates})
            appliedIDs = rec.candidateSig
        end
        view.ids, view.sig, view.sid = rec.ids, rec.sig, rec.sid
        view.candidates, view.candidateSig = rec.candidates, rec.candidateSig
        if S.masking[barKey] then
            -- A pending dynamic row already has the effect prepared.
            S.parkGlows(view)
        else
            S.syncGlows(view, proxy, proxy, rec.cd, bd, ss, width, height)
        end
        local style, nextStamp = S.styleFor(bd, ss, barKey, width, height, stamp)
        if not style then return end
        AK.styles[STYLE] = style
        if container then
            AK.RestyleSoon(STYLE)
        else
            -- AuraKit wires icon, SetApplicationCount, SetDurationCooldown and
            -- SetDurationText in the engine's creation callback. No aura reads.
            container = AK.CreateContainer(proxy, unit, {
                point = { "CENTER", proxy, "CENTER" },
                slots = { {
                    key = "shared", filter = view.filter,
                    candidateFilters = { includeSpellIDs = rec.candidates },
                    style = STYLE, extraInit = init,
                } },
            })
            assert(container, "AuraKit did not create the shared container.")
            appliedIDs, enabled = rec.candidateSig, true
        end
        stamp = nextStamp
    end

    local function hideSlot(reason)
        proxy:SetAlpha(0)
        rec.status = reason .. barKey .. (rec.note or "")
    end
    function view.place(hostile)
        if not host then return end
        local bar = barKey and ns.cdmBarFrames[barKey]
        local bd = barKey and ns.barDataByKey[barKey]
        local profile = ns.ECME and ns.ECME.db and ns.ECME.db.profile
        if not (bar and eligible(bd) and profile and profile.cdmBars and profile.cdmBars.enabled
            and not bar._visHidden and bar:IsVisible()) then
            return hideSlot("hidden bar ")
        end
        if not host:IsVisible() or not valid(host.cooldownID) or host.cooldownID ~= rec.cd then
            return hideSlot("waiting for a visible slot on ")
        end
        local x, y, w, h, actual = S.proxyRect(host, proxy, scale)
        if not x then return hideSlot("waiting for slot position on ") end
        scale = actual
        if lastX ~= x or lastY ~= y or lastW ~= w or lastH ~= h then
            -- A failed move must retry even at the previous coordinates.
            lastX, lastY = nil, nil
            proxy:ClearAllPoints()
            proxy:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
            proxy:SetSize(w, h)
            lastX, lastY, lastW, lastH = x, y, w, h
        end
        local strata, level = host:GetFrameStrata(), host:GetFrameLevel() + 14
        if proxy:GetFrameStrata() ~= strata then proxy:SetFrameStrata(strata) end
        if proxy:GetFrameLevel() ~= level then proxy:SetFrameLevel(level) end
        paint(bd, w, h)
        lastEnemy = unit == "target" and hostile
        if unit == "player" or lastEnemy then
            local alpha = ns.EffectiveBarAlpha(bd)
            if alpha == 0 then return hideSlot("hidden bar ") end
            proxy:SetAlpha(alpha)
            rec.status = rec.note and ("fixed on " .. barKey .. rec.note) or ("shared slot ready on " .. barKey)
        else
            hideSlot("waiting for an enemy target on ")
        end
    end
    local function parkSlot()
        if host or not enabled then return end
        -- The setter refreshes after changing the slot. Always re-enable
        -- it on the next bind even if that internal refresh failed.
        enabled = false
        pcall(container.SetAuraSlotEnabled, container, "shared", false)
    end
    function view.disable()
        proxy:SetAlpha(0)
        S.parkGlows(view)
        host, barKey, rec = nil, nil, nil
        if enabled and container and container.SetAuraSlotEnabled then
            if InCombatLockdown() then afterCombat.Defer(view, parkSlot)
            else parkSlot() end
        end
    end
    function view.bind(entry, icon, bk)
        rec, host, barKey = entry, icon, bk
        if container and enabled == false then
            enabled = true
            container:SetAuraSlotEnabled("shared", true)
        end
        local member = rec.equivalent and S.iconPair(rec, bk, ns.GetBarSpellData(bk))
        if rec.dirty or rec.display ~= host._phSpellID or rec.member ~= member then
            S.iconFilters(rec, member, rec.sid, host._phSpellID, S.info(rec.cd))
            rec.display, rec.dirty = host._phSpellID, nil
        end
    end
    function view.refresh(force, hostile)
        if container and unit == "target" and enabled and (force or lastEnemy ~= hostile) then
            proxy:SetAlpha(0)
            container:UpdateAllAuras()
            lastEnemy = hostile
            schedule()
        end
    end
    return view
end

local function watch(f, callback, seen)
    callback, seen = callback or schedule, seen or watched
    if seen[f] then return end
    seen[f] = true
    hooksecurefunc(f, "SetPoint", callback)
    f:HookScript("OnSizeChanged", callback)
    f:HookScript("OnShow", callback)
    f:HookScript("OnHide", callback)
end

-- The original icon stays entirely under CDM control. Follow only an EUI
-- placeholder with a viewer identity. Remember the pool key, but verify
-- ownership against the current pool before every use.
local placeholderKeys = setmetatable({}, {__mode="k"})
local function owned(icon)
    local pool = ns._placeholderFrames
    local key = placeholderKeys[icon]
    if key and pool[key] == icon then return true end
    for k, ph in pairs(pool) do
        if ph == icon then
            placeholderKeys[icon] = k
            return true
        end
    end
    return false
end
S.owned, S.watch = owned, watch

-- A native cooldown item uses one widget for personal auras, GCD and
-- recharge. The independent duration follows the selected spell when CDM
-- recycles the item or moves it to another bar.
local function findCooldownIcon(rule)
    local found, foundBar, foundKey
    for key, icons in pairs(ns.cdmBarIcons) do
        local bd, bar = ns.barDataByKey[key], ns.cdmBarFrames[key]
        if bar and eligible(bd) and bd.barType ~= "buffs" then
            for _, icon in ipairs(icons) do
                local cd, viewer = icon.cooldownID, icon.viewerFrame
                local selection = valid(cd) and S.cooldownIcons[cd]
                local sid = type(selection) == "table" and selection.sid or selection
                local fc = ns._ecmeFC[icon]
                if S.cooldownRule(selection) == rule and not secret(viewer) and viewer
                    and (viewer == EssentialCooldownViewer or viewer == UtilityCooldownViewer)
                    and not icon._isPlaceholderFrame and fc and not fc.isHostedBuff and not fc.replacesCd
                    and (not fc.barKey or fc.barKey == key) and S.cooldownSpell(fc.spellID) == rule.spell
                    and S.cooldownIconEligible(cd, sid, key) then
                    if found then return end
                    found, foundBar, foundKey = icon, bar, key
                end
            end
        end
    end
    return found, foundBar, foundKey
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
    local function bindTimer(button)
        button:SetAllPoints(proxy)
        button:SetMouseClickEnabled(false)
        button:SetMouseMotionEnabled(false)
        local label = button:CreateFontString(nil, "OVERLAY")
        label:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
        E.ApplyIconTextFont(label, E.GetFontPath("cdm"), 10, "cdm")
        label:SetTextColor(1, 1, 1, 1)
        assert(AK.SetDurationTextSafe(button, label, {}), "Duration text unavailable")
        bound = true
    end
    local function build()
        -- A partially initialized container must never become visible or
        -- be recreated on each layout pass after a binding failure.
        failed = true
        local style = "SharedDebuffsCDM:cooldown" .. rule.style
        AK.styles[style] = {width=1, height=1, noRegions=true, noTooltips=true}
        container = assert(AK.CreateContainer(proxy, "target", {
            point={"CENTER", proxy, "CENTER"},
            slots={{
                key="shared", style=style, filter={"HARMFUL"}, extraInit=bindTimer,
                candidateFilters={includeSpellIDs=rule.ids, isFromPlayerOrPlayerPet=false},
            }},
        }))
        assert(bound, "Missing shared cooldown duration binding")
        builds = builds + 1
        failed, dirty = false, false
    end
    local function place()
        local profile = ns.ECME.db and ns.ECME.db.profile
        if failed then return "timer unavailable, use /reload", "bind_failed" end
        if not (profile and profile.cdmBars and profile.cdmBars.enabled) then return "CDM disabled", "cdm_off" end
        local icon, bar, key = findCooldownIcon(rule)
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
        local ss = ns.ResolveSpellSettings(icon, ns._ecmeFC[icon].spellID, false, key)
        local show = ss and ss.showCooldownText
        if show == nil then show = bd.showCooldownText end
        if show == false then return "duration text hidden", "text_hidden" end
        if not enemyTarget() then return "waiting for an enemy target", "no_enemy" end
        local x, y, w, h, actual = S.proxyRect(icon, proxy, scale)
        if not x then return "waiting for position", "no_position" end
        scale = actual
        proxy:ClearAllPoints()
        proxy:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y)
        proxy:SetSize(w, h)
        proxy:SetFrameStrata(icon:GetFrameStrata())
        proxy:SetFrameLevel(icon:GetFrameLevel() + 14)
        if dirty then
            container:UpdateAllAuras()
            dirty = false
        end
        proxy:SetAlpha(math.min(alpha, barAlpha))
        return "timer ready on " .. S.barName(key), "ready"
    end
    driver:SetScript("OnUpdate", function(self)
        self:Hide()
        proxy:SetAlpha(0)
        local oldBuilds, oldMoves = builds, moves
        local ok, status, state = pcall(place)
        if not ok then
            S.recordError("Cooldown timer", status)
            status = "timer unavailable"
            state = failed and "bind_failed" or "placement_failed"
        end
        S.cooldownStatus[rule] = status
        if timerState ~= state or builds ~= oldBuilds or moves ~= oldMoves then
            timerState = state
            if rule.spell == 7386 then S.trace("sunder_change") end
        end
    end)
    driver:SetScript("OnEvent", function(self)
        proxy:SetAlpha(0)
        dirty = true
        self:Show()
    end)
    function driver:stop()
        self:Hide()
        self:UnregisterAllEvents()
        proxy:SetAlpha(0)
        S.cooldownStatus[rule] = nil
        lastIcon, lastBar, timerState = nil, nil, "off"
        if rule.spell == 7386 then S.trace("sunder_change") end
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

local function syncCooldown()
    local wanted = {}
    if not S.failed then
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
    for rule in pairs(wanted) do
        local driver = activeCooldownDrivers[rule]
        if driver then
            driver:Show()
        else
            driver = cooldownDrivers[rule] or newCooldownDriver(rule)
            cooldownDrivers[rule], activeCooldownDrivers[rule] = driver, driver
            driver:start()
        end
    end
end

local function scheduleCooldowns()
    for _, driver in pairs(activeCooldownDrivers) do driver:Show() end
end

-- Called only for placeholders verified against the EUI frame pool.
function S.hidePlaceholder(icon)
    icon._missingHidden = true
    icon:SetAlpha(0)
    if icon.EnableMouseMotion then icon:EnableMouseMotion(false) end
end

local function bindIcon(rec, icon, key, bd, bar, placeholder)
    if bd.barType == "buffs" and not bd.hidePlaceholderIcon then
        local sid = placeholder and icon._phSpellID or S.viewerSettingsID(ns._ecmeFC[icon], rec.sid)
        local ss = S.resolve(icon, sid, ns.GetBarSpellData(key), key)
        if nativeMissing(bd, ss) then
            rec.status = "Show When Missing on " .. key .. " (CDM handles this icon, sharing paused)"
            return
        end
        local mode = ss and ss.alwaysShow
        if placeholder and (mode == "off" or (mode ~= "on" and not bd.showInactiveBuffIcons)) then
            S.hidePlaceholder(icon)
        end
    end
    if not placeholder then
        rec.status = "native CDM icon on " .. key .. (rec.note or "")
        return
    end
    if not rec.view then
        local k = rec.unit .. ":" .. rec.cd
        views[k] = views[k] or newView(k, rec.unit)
        rec.view = views[k]
        rec.detach = rec.view.disable
    end
    rec.view.bind(rec, icon, key)
    rec.status = "slot on " .. key
    watch(icon)
    watch(bar)
    rec.bar = key
end

-- CDM may still be collecting its icons. Stop overriding this key immediately,
-- but leave the row, hooks and layout queue alone until placement or OnUpdate.
local function pause(key, err)
    local why = not secret(err) and type(err) == "string" and err or "CDM integration unavailable"
    S.flowIssues[key] = {native=true, pending=true, message="Sharing paused. " .. why}
end

-- CDM has filled the entire bar by the time a slot callback can fail.
-- Include slots we haven't reached yet, even if its route cache is stale.
-- Only build this lookup on a failure.
local function slotOwners(key)
    local owners = {}
    for _, icon in ipairs(ns.cdmBarIcons[key] or {}) do
        local cd = icon.cooldownID
        if valid(cd) then owners[cd] = key end
    end
    return owners
end

local function finishPauses(slotKey)
    local changed = false
    for key, issue in pairs(S.flowIssues) do
        if issue.pending then
            issue.pending = nil
            local slots = key == slotKey and slotOwners(key)
            S.yieldBar(key)
            for _, rec in pairs(S.entries) do
                -- Resolver failures can precede placement entirely. Only those
                -- failures need CDM's cached route ahead of the prior layout.
                local owner
                if slots then owner = rec.bar or rec.packed or slots[rec.cd]
                else owner = routedBar(rec) or rec.bar or rec.packed end
                if owner == key then
                    rec.bar, rec.packed, rec.pausedAt = nil, nil, key
                    rec.status = "sharing paused on " .. S.barName(key)
                    if rec.view and not pcall(rec.view.disable) then
                        rec.status = rec.status .. " (slot cleanup failed, use /reload)"
                    end
                end
            end
            changed = true
        end
    end
    if changed then S.syncTracking() end
end

-- Slot callbacks already run outside CDM's settings lookup.
local function runSlot(key, action, ...)
    local ok, err = pcall(action, ...)
    if ok then return true end
    pause(key, err)
    finishPauses(key)
    return false
end

local function collect()
    finishPauses()
    if not running then return end
    for _, r in pairs(S.entries) do
        r.bar, r.packed, r.note = nil, nil, nil
        if not r.pausedAt or not S.nativeOnly(r.pausedAt) then
            r.pausedAt = nil
            if r.custom then
                r.status = S.fixed and "CDM default (custom sharing needs /cdmdebuffs auto)"
                    or "no eligible custom aura on an enabled bar"
            else
                r.status = "no tracked icon on an enabled bar"
            end
        end
    end
    S.readGlows()
    if S.collectFlow then S.collectFlow() end
    for key, icons in pairs(ns.cdmBarIcons) do
        local bd, bar = ns.barDataByKey[key], ns.cdmBarFrames[key]
        if bar and not S.nativeOnly(key) and eligible(bd) then
            for i = 1, #icons do
                local icon = icons[i]
                local cd = icon.cooldownID
                local rec = valid(cd) and S.entries[cd]
                if rec then rec.pausedAt = nil end
                if rec and not rec.packed then
                    local fc = ns._ecmeFC[icon]
                    local ph = icon._isPlaceholderFrame and valid(icon._phSpellID) and owned(icon)
                        and (bd.barType == "buffs" or (fc and fc.isHostedBuff))
                    if ph or (BuffIconCooldownViewer and icon.viewerFrame == BuffIconCooldownViewer) then
                        if not runSlot(key, bindIcon, rec, icon, key, bd, bar, ph) then break end
                    end
                end
            end
        end
    end
    for _, r in pairs(S.entries) do
        -- finishPauses already retired the affected slots. Retrying a broken
        -- cleanup here would turn a local fault into a global shutdown.
        if not r.bar and not r.pausedAt and r.view then r.view.disable() end
    end
    schedule()
end

local function placeAll()
    finishPauses()
    if not running then return end
    if S.placeFlow then S.placeFlow() end
    -- Recheck at placement time, once for all target slots. The target
    -- may have changed again between an event and this frame.
    local hostile
    for _, r in pairs(S.entries) do
        if r.bar then
            if r.unit == "target" and hostile == nil then hostile = enemyTarget() end
            runSlot(r.bar, r.view.place, hostile)
        end
    end
end
events:SetScript("OnUpdate", function(self)
    self:Hide()
    if not running then return end
    local ok, err = pcall(placeAll)
    if not ok then fail(err) end
end)
local function placed()
    scheduleCooldowns()
    if not running then return end
    local ok, err = pcall(collect)
    if not ok then fail(err) end
end
local function poke(key)
    scheduleCooldowns()
    if not running then return end
    if S.masking[key] then schedule(); return end
    for _, r in pairs(S.entries) do if r.bar == key then schedule(); return end end
end
local function restyle(key)
    scheduleCooldowns()
    if not running then return end
    if S.masking[key] then S.restyleFlow(key) else poke(key) end
end
local function ranksChanged()
    if not running then return end
    for _, r in pairs(S.entries) do r.dirty = true end
    if S.bumpFlow then S.bumpFlow() end
    ns.QueueReanchor()
end
-- Overrides also fire for unrelated abilities. Only invalidate filters
-- that already include this base spell, once per pending placement.
local function overrideChanged(base)
    if not valid(base) then return end
    local refresh = S.invalidateFlowSpell(base)
    for _, r in pairs(S.entries) do
        if not r.dirty and r.ids and r.ids[base] then
            r.dirty = true
            if r.bar then refresh = true end
        end
    end
    if refresh then ns.QueueReanchor() end
end
-- A reused timer can show at the previous bar width before CDM's deferred
-- viewer notification. Ask the same throttled queue to run on a repeat
-- cast. Only listen once a compact row has actually hosted a native timer.
local watchingTimers = false
function S.watchNativeTimers()
    if not watchingTimers then
        events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
        watchingTimers = true
    end
end
events:SetScript("OnEvent", function(self, event, arg, castGUID, spellID)
    if not running then return end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if valid(spellID) and S.needsNativeTimer(nil, spellID) and next(S.masking) then
            ns.QueueReanchor()
        end
        return
    end
    if event == "COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED" then overrideChanged(arg); return end
    -- A viewer reload can change only the linked aura IDs, leaving both
    -- the displayed spell and the learned ranks unchanged.
    if event == "SPELLS_CHANGED" or event == "COOLDOWN_VIEWER_DATA_LOADED"
        or event == "COOLDOWN_VIEWER_TABLE_HOTFIXED" then ranksChanged(); return end
    if event == "UI_SCALE_CHANGED" then ns.QueueReanchor() end
    if event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_ENTERING_WORLD"
        or event == "UNIT_FACTION" or event == "UNIT_FLAGS" then
        local force = event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_ENTERING_WORLD"
        if force then S.retryFlow() end
        local hostile = enemyTarget()
        S.refreshFlow(force, hostile)
        for _, r in pairs(S.entries) do
            if r.bar and r.unit == "target" then runSlot(r.bar, r.view.refresh, force, hostile) end
        end
        -- On flag events only the rows or slots that changed need placement.
        if not force then return end
        if event == "PLAYER_ENTERING_WORLD" then ranksChanged() end
    end
    schedule()
end)

local function needsTracking()
    if S.failed then return false end
    -- A peer may have no visible icons while CDM rebuilds its viewer.
    -- Only suspend the resolver if every configured rule has failed.
    for _, rec in pairs(S.entries) do
        if not S.nativeOnly(rec.pausedAt) then return true end
    end
    return false
end

-- Secure post-hooks cannot be removed. Install them once, on first use.
-- Release the resolver and gameplay events when there are no active rules.
function S.syncTracking()
    syncCooldown()
    local wanted = needsTracking()
    if not installed and (wanted or next(activeCooldownDrivers)) then
        hooksecurefunc(ns, "CDM_AuraIconsPlaced", placed)
        hooksecurefunc(ns, "CDM_KeptAuraPoke", poke)
        hooksecurefunc(ns, "CDM_AuraIconsRestyle", restyle)
        if ns.CDM_AuraIconsRanksChanged then hooksecurefunc(ns, "CDM_AuraIconsRanksChanged", ranksChanged) end
        installed = true
    end
    if running == wanted then return end
    running = wanted
    S.trackGlows(wanted)
    if not running then
        events:Hide()
        events:UnregisterAllEvents()
        watchingTimers = false
        if wrapper and ns.ResolveSpellSettings == wrapper then ns.ResolveSpellSettings = S.resolve end
        wrapper = nil
        return
    end
    -- Another addon can wrap our resolver. Leave any old link inert.
    local base = ns.ResolveSpellSettings
    local function resolve(frame, id, sd, key, ...)
        local original = base(frame, id, sd, key, ...)
        -- CDM passes false for lazy repaint lookups, never for placement.
        if wrapper ~= resolve or sd == false or not frame or secret(key) or type(key) ~= "string" then
            return original
        end
        local ok, result = pcall(settings, original, frame, id, key)
        if ok then return result end
        pause(key, result)
        schedule()
        return original
    end
    S.resolve, wrapper, ns.ResolveSpellSettings = base, resolve, resolve
    S.bumpFlow()
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("PLAYER_TARGET_CHANGED")
    events:RegisterEvent("UI_SCALE_CHANGED")
    events:RegisterEvent("SPELLS_CHANGED")
    events:RegisterEvent("COOLDOWN_VIEWER_DATA_LOADED")
    events:RegisterEvent("COOLDOWN_VIEWER_TABLE_HOTFIXED")
    events:RegisterEvent("COOLDOWN_VIEWER_SPELL_OVERRIDE_UPDATED")
    events:RegisterUnitEvent("UNIT_FACTION", "target", "player")
    events:RegisterUnitEvent("UNIT_FLAGS", "target", "player")
end
