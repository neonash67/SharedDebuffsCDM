if EUI_CLIENT_BLOCKED then return end
local _, S = ...
local E = EllesmereUI
local white = "Interface\\Buttons\\WHITE8x8"
local anchors = {
    left = {"LEFT", "LEFT", 5, 0}, right = {"RIGHT", "RIGHT", -5, 0},
    top = {"BOTTOM", "TOP", 0, 5}, bottom = {"TOP", "BOTTOM", 0, -5},
    center = {"CENTER", "CENTER", 0, 0},
}

-- EUI's NewInternals raises on missing fields. Optional styling helpers
-- must permit the local defaults when an EUI update removes a field.
local function optional(key)
    local style = S.ns._buffBarInternals
    if type(style) == "table" then return rawget(style, key) end
end

local function text(layer, bar, cfg, part, pos, verticalTimer)
    local label = layer:CreateFontString(nil, "OVERLAY")
    local setFont, setColor = optional("SetFont"), optional("SetTBBTextColor")
    local size = cfg[part .. "Size"] or 11
    if type(setFont) == "function" then
        setFont(label, size)
    elseif E.ApplyModuleFont then
        E.ApplyModuleFont(label, nil, size, "cdm")
    else
        label:SetFontObject(GameFontNormalSmall)
    end
    if type(setColor) == "function" then
        setColor(label, cfg, part)
    else
        label:SetTextColor(1, 1, 1, 0.9)
    end
    local point, anchor, x, y = unpack(anchors[pos] or anchors.center)
    if verticalTimer and (pos == "left" or pos == "right") then
        point, x = anchor == "LEFT" and "RIGHT" or "LEFT", -x
    end
    label:SetPoint(point, bar, anchor, x + (cfg[part .. "X"] or 0), y + (cfg[part .. "Y"] or 0))
    label:SetJustifyH((point == "LEFT" or point == "RIGHT") and point or "CENTER")
    return label
end

local function border(layer, cfg)
    local size = cfg.borderSize or 0
    if size <= 0 or (cfg.borderTexture and cfg.borderTexture ~= "" and cfg.borderTexture ~= "solid") then return end
    local pixels = E.BorderPx and E.BorderPx(cfg.borderSizePx, size, "solid")
    if pixels and E.PP and E.PP.mult then size = pixels * E.PP.mult end
    for _, side in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
        local edge = layer:CreateTexture(nil, "ARTWORK")
        if side == "TOP" or side == "BOTTOM" then
            edge:SetPoint(side .. "LEFT", layer)
            edge:SetPoint(side .. "RIGHT", layer)
            edge:SetHeight(size)
        else
            edge:SetPoint("TOP" .. side, layer, "TOP" .. side, 0, -size)
            edge:SetPoint("BOTTOM" .. side, layer, "BOTTOM" .. side, 0, size)
            edge:SetWidth(size)
        end
        edge:SetColorTexture(cfg.borderR or 0, cfg.borderG or 0, cfg.borderB or 0, cfg.borderA or 1)
    end
end

local function spark(bar, vertical, reverse, width, height)
    local light = bar:CreateTexture(nil, "OVERLAY")
    light:SetTexture("Interface\\AddOns\\EllesmereUI\\media\\cast_spark.tga")
    light:SetBlendMode("ADD")
    light:SetSnapToPixelGrid(false)
    light:SetTexelSnappingBias(0)
    light:SetSize(vertical and width or 8, vertical and 8 or height)
    if vertical then
        light:SetTexCoord(0, 1, 1, 1, 0, 0, 1, 0)
        light:SetPoint("CENTER", bar:GetStatusBarTexture(), reverse and "BOTTOM" or "TOP")
    else
        light:SetPoint("CENTER", bar:GetStatusBarTexture(), reverse and "LEFT" or "RIGHT")
    end
end

-- CDM also uses fill alpha to choose between a textured and a solid
-- background. Keep initial paint and later colour edits on the same path.
function S.paintBarColors(bar, bg, cfg)
    local ns = S.ns
    bar:SetStatusBarColor(cfg.fillR or optional("_classR") or 1,
        cfg.fillG or optional("_classG") or 1, cfg.fillB or optional("_classB") or 1, cfg.fillA or 1)
    if ns.PaintTBBBackground then
        ns.PaintTBBBackground(bg, cfg, false)
    else
        bg:SetColorTexture(cfg.bgR or 0, cfg.bgG or 0, cfg.bgB or 0, cfg.bgA or 0.4)
    end
end

function S.barShowsTimer(cfg)
    return cfg.showTimer ~= false and cfg.timerPosition ~= "none"
end

local function namePosition(cfg)
    if cfg.verticalOrientation then return end
    local pos = cfg.namePosition or (cfg.showName == false and "none" or "left")
    if pos ~= "none" then return pos end
end

local function nameText(layer, bar, cfg, pos, name, width)
    local label = text(layer, bar, cfg, "name", pos)
    label:SetText(name)
    label:SetWordWrap(cfg.nameWrap == true)
    label:SetMaxLines(cfg.nameWrap and 2 or 1)
    label:SetWidth(math.max(1, cfg.nameWrap and (width - 12 - (S.barShowsTimer(cfg) and 50 or 0)) or width * 0.85))
end

local function iconInfo(cfg, w, h)
    if cfg.iconDisplay == "left" or cfg.iconDisplay == "right" then
        local icon = C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(cfg.spellID)
        if not E.IsSecret(icon) and (type(icon) == "number" or type(icon) == "string") then
            local inset = cfg.verticalOrientation and math.min(w, h - 1) or math.min(h, w - 1)
            if inset > 0 then return inset, icon end
        end
    end
    return 0
end

-- The native timer and icon share one selection. For an automatic name,
-- let the same container show a pre-labelled slot for each disjoint family.
-- Slots don't contribute to group layout. Nothing reads the active spell,
-- button visibility or a restricted frame's dimensions.
function S.addBarNames(slot)
    -- Related effects use one label for all sources. The game chooses the icon
    -- and duration, even if several candidates turn out to coexist.
    if not slot.member.partner then return end
    local cfg, container = slot.cfg, slot.container
    local pos = namePosition(cfg)
    if not pos or (cfg.customName and cfg.customName ~= "") then return end
    local inset = iconInfo(cfg, slot.w, slot.h)
    local width = slot.w - inset
    local offset = cfg.iconDisplay == "left" and inset or 0
    local anchor = slot.flow and container or slot.proxy
    slot.labels = true
    for i, member in ipairs({slot.member, slot.member.partner}) do
        local name = C_Spell.GetSpellName(i == 1 and cfg.spellID or member.id)
        assert(not E.IsSecret(name) and type(name) == "string" and name ~= "", "Missing equivalent spell name")
        local bound = false
        container:AddAuraSlot("name" .. i, "HARMFUL", {
            templateNames={"DisableUntrustedLayoutScriptsTemplate"},
            candidateFilters={includeSpellIDs=member.ids},
            initializeFrame=function(button)
                button:EnableMouse(false)
                button:SetFrameLevel(container:GetFrameLevel() + 6)
                button:SetSize(width, slot.h)
                button:SetPoint("TOPLEFT", anchor, "TOPLEFT", offset, 0)
                nameText(button, button, cfg, pos, name, width)
                bound = true
            end,
        })
        assert(bound, "Could not bind equivalent spell name")
    end
end

function S.makeBarArt(button, cfg, w, h, member, labels)
    local ns = S.ns
    local bar = CreateFrame("StatusBar", nil, button)
    local vertical = cfg.verticalOrientation == true
    local reverse = cfg.reverseFill == true
    local way = cfg.iconDisplay
    local inset, icon = iconInfo(cfg, w, h)
    if inset > 0 then
        local picture = button:CreateTexture(nil, "ARTWORK")
        local point = way == "left" and "TOPLEFT" or (vertical and "BOTTOMLEFT" or "TOPRIGHT")
        picture:SetPoint(point, button)
        picture:SetSize(inset, inset)
        if member then button:SetIcon(picture) else picture:SetTexture(icon) end
        picture:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    end
    local start, finish = way == "left" and inset or 0, way == "right" and inset or 0
    bar:SetPoint("TOPLEFT", button, "TOPLEFT", vertical and 0 or start, vertical and -start or 0)
    bar:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", vertical and 0 or -finish, vertical and finish or 0)
    bar:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL")
    bar:SetReverseFill(reverse)
    local textures = ns.TBB_TEXTURES or optional("TBB_TEXTURES")
    local texture = E.ResolveTexturePath and E.ResolveTexturePath(textures, cfg.texture or "none", white)
    bar:SetStatusBarTexture(texture or white)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(bar)
    S.paintBarColors(bar, bg, cfg)
    local fillW, fillH = vertical and w or w - inset, vertical and h - inset or h
    if cfg.showSpark and not (cfg.stackBasedBar and cfg.stackThresholdMaxEnabled) then
        spark(bar, vertical, reverse, fillW, fillH)
    end
    if ns.ApplyTBBTickMarks and cfg.stackThresholdMaxEnabled and type(cfg.stackThresholdTicks) == "string" then
        ns.ApplyTBBTickMarks(bar, cfg, {}, vertical, bar, fillW, fillH)
    end

    local layer = CreateFrame("Frame", nil, button)
    layer:SetAllPoints(button)
    layer:SetFrameLevel(bar:GetFrameLevel() + 1)
    border(layer, cfg)
    local timer, stacks
    if S.barShowsTimer(cfg) then
        timer = text(layer, bar, cfg, "timer", cfg.timerPosition or "right", vertical)
    end
    if cfg.stacksPosition ~= "none" then stacks = text(layer, bar, cfg, "stacks", cfg.stacksPosition or "center") end
    local namePos = namePosition(cfg)
    if namePos and not labels then
        local name = cfg.customName
        if (not name or name == "") and C_Spell.GetSpellName then name = C_Spell.GetSpellName(cfg.spellID) end
        if E.IsSecret(name) or type(name) ~= "string" then name = cfg.name or tostring(cfg.spellID) end
        nameText(layer, bar, cfg, namePos, name, fillW)
    end
    return bar, timer, stacks, bg
end
