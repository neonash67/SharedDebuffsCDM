if EUI_CLIENT_BLOCKED then return end
local name, S = ...
local E = EllesmereUI
local history, window = {}
local dirty = true
local diagnosticsAddon = "SharedDebuffsDiagnostics"
local function safe(text)
    if issecretvalue and issecretvalue(text) then return "" end
    if type(text) ~= "string" then return "" end
    return (text:gsub("[|%c]", " "))
end

function S.say(message)
    message = safe(message)
    if message == "" then return end
    if #history >= 100 then table.remove(history, 1) end
    history[#history+1] = message
    dirty = true
end

function S.showHelp(emit, all)
    emit(all and "Shared Debuffs commands" or "More Shared Debuffs commands")
    if all then
        emit("/sdb or /sdb messages - Open the command window")
        emit("/sdb help - List commands in chat")
        emit("/sdb overview - Show addon and icon status")
        emit("/sdb cooldowns - Show Cooldowns and Utility status")
        emit("/sdb buffs - Show Buffs icon status")
        emit("/sdb bars - List Tracking Bars and their settings")
        emit("/cdmdebuffs also accepts all /sdb commands.")
    end
    emit("/sdb auto - Use automatic icon layout")
    emit("/sdb fixed - Use fixed icon slots")
    emit("/sdb reset - Clear icon sharing choices and reset layout")
    emit("/sdb bar <number> target - Track an aura on your target")
    emit("/sdb bar <number> others - Track target debuffs excluding your own and your pet's")
    emit("/sdb bar <number> player - Track an aura on yourself")
    emit("/sdb bar <number> equivalent - Include supported equivalents or related effects on your target")
    emit("/sdb bar <number> default - Return the bar to CDM Default")
    if not C_AddOns.IsAddOnLoaded(diagnosticsAddon) then return end
    emit("Diagnostics commands")
    if type(SharedDebuffsDiagnosticSample) == "function" then
        emit("/sdb simulate - Toggle a simulated error on the native Faerie Fire cooldown menu")
    end
    if type(SharedDebuffsDiagnosticTestReport) == "function" then
        emit("/sdb testreport or /sddiag testreport - Preview a simulated spell report")
    end
    if SharedDebuffsDiagnosticCatalogue then
        emit("/sddiag catalogue - Scan CDM entries outside combat, then /reload to save")
    end
    if all then
        emit("/sddiag or /sddiag status - Show recording status")
        emit("/sddiag mark - Add a timestamped mark")
        emit("/sddiag passive - Start or return to passive recording")
        emit("/sddiag off - Stop recording")
    end
    emit("/sddiag detail - Start a 2-minute detailed capture")
    emit("/sddiag detail <minutes> - Start a detailed capture for 1 to 60 minutes")
end

local function diagnosticReply(message)
    message = safe(message)
    if message ~= "" then S.say("Diagnostics - " .. message) end
end

function SharedDebuffsShowDiagnostic(replies)
    for _, message in ipairs(replies) do diagnosticReply(message) end
    S.openStatus(true)
end

local function runDiagnostic(arg)
    if not C_AddOns.IsAddOnLoaded(diagnosticsAddon) then return end
    local handler = SharedDebuffsRunDiagnostic
    local ok
    S.say("/sddiag" .. (arg == "" and "" or " " .. arg))
    if type(handler) == "function" then
        ok = pcall(handler, arg, diagnosticReply)
    elseif type(SlashCmdList.SHAREDDEBUFFSDIAGNOSTICS) == "function" then
        ok = pcall(SlashCmdList.SHAREDDEBUFFSDIAGNOSTICS, arg)
        if ok then S.say("Diagnostics sent its reply to chat. Update Diagnostics for replies here.") end
    end
    if not ok then S.say("Diagnostics command failed.") end
end

local function createWindow()
    local font = E and E.GetFontPath and E.GetFontPath() or STANDARD_TEXT_FONT
    local ar, ag, ab = 220/255, 167/255, 127/255
    if E and E.GetAccentColor then
        local r, g, b = E.GetAccentColor()
        if r and g and b then ar, ag, ab = r, g, b end
    end
    local frame = CreateFrame("Frame", "SharedDebuffsStatusWindow", UIParent)
    frame:Hide()
    frame:SetFrameStrata("DIALOG")
    frame:SetSize(790, 482)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    local saved = type(SharedDebuffsCDMDB) == "table" and SharedDebuffsCDMDB.windowPosition
    if type(saved) == "table" and type(saved.x) == "number" and type(saved.y) == "number" then
        frame:SetPoint("CENTER", UIParent, "CENTER", saved.x, saved.y)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    table.insert(UISpecialFrames, "SharedDebuffsStatusWindow")

    local function fill(parent, r, g, b, a)
        local texture = parent:CreateTexture(nil, "BACKGROUND")
        texture:SetAllPoints()
        texture:SetColorTexture(r, g, b, a or 1)
        return texture
    end
    local function label(parent, text, size, r, g, b)
        local fs = parent:CreateFontString(nil, "OVERLAY")
        fs:SetFont(font, size, "")
        fs:SetTextColor(r or .92, g or .89, b or .86)
        fs:SetText(text)
        return fs
    end
    local function rule(x, y, width, height)
        local texture = frame:CreateTexture(nil, "ARTWORK")
        texture:SetPoint("TOPLEFT", x, -y)
        texture:SetSize(width, height)
        texture:SetColorTexture(ar, ag, ab, .38)
    end
    local function button(title, x, y, width, action)
        local btn = CreateFrame("Button", nil, frame)
        btn:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y)
        btn:SetSize(width, 28)
        btn.bg = fill(btn, .13, .11, .10, .90)
        btn.title = label(btn, title, 14)
        btn.title:SetPoint("CENTER")
        btn:SetScript("OnEnter", function(self) self.bg:SetColorTexture(.26, .20, .16) end)
        btn:SetScript("OnLeave", function(self) self.bg:SetColorTexture(.13, .11, .10, .90) end)
        btn:SetScript("OnClick", action)
        return btn
    end

    fill(frame, .08, .07, .065)
    local backdrop = frame:CreateTexture(nil, "BORDER")
    backdrop:SetAllPoints()
    -- Sample the interior of the installed Forever theme image.
    local bg = E and E._THEME_BG_FILES and E._THEME_BG_FILES["EllesmereUI Forever"]
    backdrop:SetTexture("Interface\\AddOns\\EllesmereUI\\media\\" ..
        (bg or "backgrounds\\eui-bg-forever-compressed.png"))
    backdrop:SetTexCoord(.28, .83, .24, .80)
    backdrop:SetAlpha(.88)
    rule(0, 0, 790, 1)
    rule(0, 481, 790, 1)
    rule(0, 0, 1, 482)
    rule(789, 0, 1, 482)
    rule(0, 50, 790, 1)
    rule(178, 51, 1, 430)

    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT")
    header:SetSize(738, 50)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() frame:StartMoving() end)
    header:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local x, y = frame:GetCenter()
        local cx, cy = UIParent:GetCenter()
        if x and cx and type(SharedDebuffsCDMDB) == "table" then
            SharedDebuffsCDMDB.windowPosition = {x=x-cx, y=y-cy}
        end
    end)
    label(header, "Shared Debuffs", 20, ar, ag, ab):SetPoint("LEFT", 16, 0)
    label(header, C_AddOns.GetAddOnMetadata(name, "Version") or "", 13):SetPoint("RIGHT", -9, 0)
    button("X", 744, 11, 30, function() frame:Hide() end)

    local search = CreateFrame("EditBox", nil, frame)
    search:SetSize(328, 28)
    search:SetPoint("TOPLEFT", 196, -63)
    search:SetFont(font, 14, "")
    search:SetAutoFocus(false)
    search:SetMaxLetters(100)
    search:SetTextInsets(9, 9, 0, 0)
    fill(search, .08, .07, .065, .88)
    local placeholder = label(search, "Filter output", 14, .70, .67, .64)
    placeholder:SetPoint("LEFT", 9, 0)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

    local viewHeight = 323
    local scroll = CreateFrame("ScrollFrame", nil, frame)
    scroll:SetPoint("TOPLEFT", 196, -100)
    scroll:SetSize(557, viewHeight)
    scroll:EnableMouseWheel(true)
    fill(scroll, .035, .031, .028, .46)

    local output = CreateFrame("EditBox", nil, scroll)
    output:SetMultiLine(true)
    output:SetAutoFocus(false)
    output:SetFont(font, 14, "")
    output:SetTextColor(.93, .90, .86)
    output:SetWidth(557)
    output:SetTextInsets(9, 9, 5, 5)
    scroll:SetScrollChild(output)
    output:SetPoint("TOPLEFT", scroll, "TOPLEFT")

    local slider = CreateFrame("Slider", nil, frame)
    slider:SetOrientation("VERTICAL")
    slider:SetSize(10, viewHeight)
    slider:SetPoint("TOPRIGHT", -18, -100)
    fill(slider, .12, .10, .09)
    local thumb = slider:CreateTexture(nil, "ARTWORK")
    thumb:SetSize(8, 34)
    thumb:SetColorTexture(ar, ag, ab, .8)
    slider:SetThumbTexture(thumb)
    slider:SetScript("OnValueChanged", function(_, value) scroll:SetVerticalScroll(value) end)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        slider:SetValue(slider:GetValue() - delta * 46)
    end)
    local function updateRange(_, _, height)
        local limit = math.max(0, height - viewHeight)
        slider:SetMinMaxValues(0, limit)
        slider:SetValue(math.min(limit, slider:GetValue()))
        slider:SetShown(limit > 0)
    end
    output:SetScript("OnSizeChanged", updateRange)
    output:SetScript("OnCursorChanged", function(_, _, y, _, height)
        if not output:HasFocus() then return end
        local position = slider:GetValue()
        if -y < position then
            slider:SetValue(-y)
        elseif -y + height > position + viewHeight then
            slider:SetValue(-y + height - viewHeight)
        end
    end)

    -- Keep reports separate from session messages, even while diagnostics run.
    local report
    local query, displayed = "", ""
    local function refresh()
        local lines = {}
        for _, line in ipairs(report or history) do
            if query == "" or line:lower():find(query, 1, true) then
                lines[#lines+1] = line
            end
        end
        local text = table.concat(lines, "\n")
        if text == "" then text = query == "" and "No messages this session." or "No matching results." end
        dirty = false
        if displayed == text then return end
        displayed = text
        output:SetText(displayed)
        output:SetCursorPosition(#displayed)
        updateRange(nil, nil, output:GetHeight())
        slider:SetValue(math.max(0, output:GetHeight() - viewHeight))
    end

    output:SetScript("OnTextChanged", function(self, userInput)
        -- Preserve native mouse selection and clipboard shortcuts.
        if userInput then self:SetText(displayed) end
    end)
    output:SetScript("OnEscapePressed", function() frame:Hide() end)
    search:SetScript("OnTextChanged", function(_, userInput)
        if not userInput then return end
        local text = search:GetText()
        query = safe(text):lower()
        placeholder:SetShown(query == "")
        refresh()
    end)
    local function clearSearch()
        search:ClearFocus()
        search:SetText("")
        query = ""
        placeholder:Show()
    end

    label(frame, "Commands", 14, ar, ag, ab):SetPoint("TOPLEFT", 18, -66)
    local actions = {
        {"Overview", "overview"}, {"Tracking Bars", "bars"},
        {"Cooldowns", "cooldowns"}, {"Buffs", "buffs"},
    }
    for i, item in ipairs(actions) do
        local command = item[2]
        button(item[1], 12, 89 + (i-1)*31, 154, function() S.runCommand(command) end)
    end

    local diagTitle = label(frame, "Diagnostics", 14, ar, ag, ab)
    diagTitle:SetPoint("TOPLEFT", 18, -229)
    local diagActions = {
        -- Row and optional column (zero-based). Keep longer labels full width.
        {"Mark", "mark", 0, 0}, {"Status", "", 0, 1},
        {"Detail 30 min", "detail 30", 1}, {"Detail 60 min", "detail 60", 2},
        {"Passive", "passive", 3, 0}, {"Stop", "off", 3, 1},
        {"Catalogue", "catalogue", 4}, {"Test Report", "testreport", 5},
        {"Simulate", "simulate", 6},
    }
    local diagButtons = {}
    for i, item in ipairs(diagActions) do
        local command, row, column = item[2], item[3], item[4]
        local width = column and 75 or 154
        diagButtons[i] = button(item[1], 12 + (column or 0)*79, 247 + row*26, width, function()
            if command == "testreport" or command == "simulate" then S.runCommand(command) return end
            runDiagnostic(command)
            frame.showOutput(true)
        end)
        diagButtons[i]:SetSize(width, 24)
    end
    local function updateDiagnostics()
        local loaded = C_AddOns.IsAddOnLoaded(diagnosticsAddon)
        diagTitle:SetShown(loaded)
        for i, btn in ipairs(diagButtons) do
            if diagActions[i][2] == "simulate" then
                btn.title:SetText(S.simulating and "Stop Simulation" or "Simulate")
            end
            btn:SetShown(loaded and (diagActions[i][2] ~= "simulate" or type(SharedDebuffsDiagnosticSample) == "function")
                and (diagActions[i][2] ~= "catalogue" or SharedDebuffsDiagnosticCatalogue == true)
                and (diagActions[i][2] ~= "testreport" or type(SharedDebuffsDiagnosticTestReport) == "function"))
        end
    end
    frame:RegisterEvent("ADDON_LOADED")
    frame:SetScript("OnEvent", function(_, _, addon)
        if addon == diagnosticsAddon then updateDiagnostics() end
    end)

    button("Help", 12, 436, 154, function()
        S.showHelp(S.say, false)
        frame.showOutput(true)
    end)
    button("Clear", 196, 436, 82, function()
        output:ClearFocus()
        if report then
            frame.showOutput(true)
            return
        end
        wipe(history)
        clearSearch()
        refresh()
    end)
    button("Select all", 654, 436, 119, function()
        search:ClearFocus()
        if dirty then refresh() end
        output:SetFocus()
        output:HighlightText()
    end)
    label(frame, "Ctrl+C to copy", 13, .72, .69, .65):SetPoint("RIGHT", frame, "TOPLEFT", 635, -450)
    frame:SetScript("OnHide", function()
        search:ClearFocus()
        output:ClearFocus()
    end)
    frame:SetScript("OnUpdate", function()
        -- Leave the displayed text in place while the player selects or copies it.
        if dirty and not output:HasFocus() then refresh() end
    end)
    frame.showOutput = function(clearFilter, lines)
        if report or lines then
            clearFilter = true
            frame:SetFrameStrata(lines and "FULLSCREEN_DIALOG" or "DIALOG")
        end
        report = lines
        if clearFilter then
            output:ClearFocus()
            clearSearch()
        end
        updateDiagnostics()
        frame:Show()
        if not output:HasFocus() then refresh() end
        if report then
            output:SetFocus()
            output:HighlightText(0, #report[1])
            slider:SetValue(0)
        end
    end
    return frame
end

function S.openStatus(clearFilter, report)
    if not window then window = createWindow() end
    window.showOutput(clearFilter, report)
end

function S.openSpellReport(details, sample)
    if sample then details = "TEST REPORT - Simulated data. Do not submit.\n" .. details end
    S.openStatus(true, {
        details,
        "",
        "Review the selected report and press Ctrl+C. Nothing is sent automatically.",
        sample and "Practice copying only. Do not post this sample. Use /sdb to return to messages."
            or "Paste it into a GitHub issue or a CurseForge comment. Tell us what you expected and how to reproduce it.",
        "GitHub",
        "https://github.com/neonash67/SharedDebuffsCDM/issues",
        "CurseForge",
        "https://www.curseforge.com/wow/addons/shared-debuffs-for-ellesmereui-cdm/comments",
    })
end
