if EUI_CLIENT_BLOCKED then return end
local _, S = ...
if S.failed then return end
local E, ns, AC = EllesmereUI, S.ns, S.AC
local secret = E.IsSecret
local _, class = UnitClass("player")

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
