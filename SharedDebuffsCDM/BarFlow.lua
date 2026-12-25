if EUI_CLIENT_BLOCKED then return end
local _, S = ...
if S.failed then return end
local AK = S.AK
local key = "shared"

local directions = {
    RIGHT = {start="TOPLEFT", finish="TOPRIGHT", x=-1, y=0},
    DOWN = {start="TOPLEFT", finish="BOTTOMLEFT", x=0, y=1},
    LEFT = {start="TOPRIGHT", finish="TOPLEFT", x=1, y=0, reverse=true},
    UP = {start="BOTTOMLEFT", finish="TOPLEFT", x=0, y=-1, reverse=true},
}

-- The engine lays out the bar art from TOPLEFT in every direction. A cell
-- with no aura consumes one unit of padding, which the next anchor cancels.
-- A populated cell adds the configured bar extent and spacing to that unit.
local function layout(slot, horizontal, gap)
    local w = slot.w + (horizontal and gap or 0)
    local h = slot.h + (horizontal and 0 or gap)
    assert(w >= 0 and h >= 0 and w < math.huge and h < math.huge, "Invalid Tracking Bar spacing")
    return {elementWidth=w, elementHeight=h}
end

local function pad(container, horizontal)
    container:SetFlowLayoutPadding(0, horizontal and 1 or 0, 0, horizontal and 0 or 1)
end

local function point(slot, previous, direction, gap)
    local x, y = direction.x, direction.y
    if previous then
        return direction.start, previous.container, direction.finish, x, y
    end
    -- LEFT and UP anchor the far edge of the cell. Move it past the proxy
    -- by the reserved spacing and padding so the actual art starts on it.
    local offset = direction.reverse and (gap + 1) or 0
    return direction.start, slot.proxy, direction.start, x * offset, y * offset
end

function S.createBarFlow(slot, ids, init, grow, gap)
    local direction = assert(directions[grow], "Invalid Tracking Bar growth direction")
    local horizontal = direction.x ~= 0
    local size = layout(slot, horizontal, gap)
    local container = AK.CreateContainerShell(slot.proxy, {point={point(slot, nil, direction, gap)}})
    slot.container = container
    assert(container.SetFlowLayoutPadding and container.SetAuraGroupLayout, "Missing Forever group layout API")
    pad(container, horizontal)
    if slot.member then S.addBarNames(slot) end
    AK.AddGroupToContainer(container, {
        key=key, style="SharedDebuffsCDM_Bar", extraInit=init, maxFrameCount=1,
        filter={slot.unit == "target" and "HARMFUL" or "HELPFUL"},
        candidateFilters={includeSpellIDs=ids}, layout=size,
    })
    AK.FinishContainer(container, slot.unit)
    slot.flowHorizontal, slot.flowGap = horizontal, gap
end

function S.placeBarFlow(slot, previous, grow, gap)
    local direction = assert(directions[grow], "Invalid Tracking Bar growth direction")
    local horizontal = direction.x ~= 0
    local container = slot.container
    if slot.flowHorizontal ~= horizontal or slot.flowGap ~= gap then
        local size = layout(slot, horizontal, gap)
        if slot.flowHorizontal ~= horizontal then pad(container, horizontal) end
        container:SetAuraGroupLayout(key, size)
        slot.flowHorizontal, slot.flowGap = horizontal, gap
    end
    container:SetPoint(point(slot, previous, direction, gap))
end
