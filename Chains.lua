local addon, chains = ...
local db = GetLibQuestieDB and GetLibQuestieDB(5, addon)
if not db or not db.Quest then return end
chains.db = db
local Q = db.Quest
local previous, following, incomplete = {}, {}, {}
local started, ready, onReady
local paths, indexedLevel = {}, 0

-- {turn-in, pickup}. Only journal-backed links supply a missing predecessor.
-- Guide handoffs are suggestions, never requirements for the pickup.
local connections = {
    {95283, 95284, journal = true}, -- The Missing Kor'kron -> The Elite of the Elite
    {98325, 4903, journal = true},  -- Blood and Thunder -> Warlord's Command
    {7564, 7623, journal = true},   -- Wildeyes -> Lord Banehollow
    {359, 356},     -- Forsaken Duties -> Rear Guard Patrol
    {445, 447},     -- Delivery to Silverpine Forest -> A Recipe For Death
    {3221, 447},    -- Speak with Renferrel -> A Recipe For Death
    {429, 447},     -- Wild Hearts -> A Recipe For Death
    {12, 65},       -- The People's Militia -> The Defias Brotherhood
    {95141, 93786}, -- Report to Rog'mar -> A Message in Blood
    {95141, 93787}, -- Report to Rog'mar -> Food for the Taking
    {3517, 92346},  -- Stealing Knowledge -> Beneath Nordrassil
    {88813, 92345}, -- The Head of the Serpent -> Beneath Nordrassil
    {2982, 3445},   -- The High Wilderness -> The Sunken Temple
    {7601, 8420},   -- What Niby Commands -> Hot and Itchy
}

-- A second distinct link is a fork/merge. Never pick an arbitrary alternative.
local function link(index, id, other)
    if index[id] == nil then index[id] = other
    elseif index[id] ~= other then index[id] = false end
end

local function connect(a, b)
    if not a or not b or a <= 0 or b <= 0 or a == b then return end
    if not Q.Exists(a) then incomplete[b] = true; return end
    if not Q.Exists(b) then incomplete[a] = true; return end
    link(previous, b, a)
    local first = following[a]
    if first ~= nil and first ~= b then chains.RecordFork(a, first, b) end
    link(following, a, b)
end

-- Apply newly eligible connections on the first log refresh after leveling.
local function updateConnections()
    local level = UnitLevel("player")
    if level <= indexedLevel then return end
    local _, _, classID = UnitClass("player")
    local classMask = 2 ^ (classID - 1)
    for _, entry in ipairs(connections) do
        local from, to = entry[1], entry[2]
        if previous[to] == nil and Q.Exists(from) and Q.Exists(to) then
            local minimum = Q.requiredLevel(to) or 1
            local classes = Q.requiredClasses(to) or 0
            if minimum <= level and (classes == 0 or bit.band(classes, classMask) ~= 0) then
                if entry.journal then
                    connect(from, to)
                else
                    chains.RecordFork(from, following[from], to, true)
                end
            end
        end
    end
    indexedLevel = level
    paths = {}
    chains.ResetLeadCache()
end

-- Many quests only specify their predecessor. Build the reverse links once,
-- off the login path, without loading every quest's name or reward data.
local function startIndex()
    if started then return end
    started = true
    local ids, i = Q.GetAllIds(), 1
    local function batch()
        local last = math.min(i + 149, #ids)
        while i <= last do
            local id = ids[i]
            local single, group = Q.preQuestSingle(id), Q.preQuestGroup(id)
            if single then for _, from in ipairs(single) do connect(from, id) end end
            if group then for _, from in ipairs(group) do connect(from, id) end end
            connect(id, Q.nextQuestInChain(id))
            i = i + 1
        end
        if i <= #ids then C_Timer.After(0, batch); return end
        ready = true
        onReady()
    end
    C_Timer.After(0, batch)
end

local function pathFor(id)
    if not ready then startIndex(); return end
    if paths[id] ~= nil then return paths[id] end
    if not previous[id] and not following[id] then return end
    local path, seen = {}, {}
    local function walk(step, links)
        while step do
            if seen[step] then return false end
            seen[step] = true
            path[#path + 1] = step
            if incomplete[step] or previous[step] == false or following[step] == false then
                path.ambiguous = true
            end
            step = links[step]
        end
        return true
    end
    if not walk(id, previous) then paths[id] = false; return end
    path.position = #path
    for i = 1, math.floor(#path / 2) do
        local j = #path - i + 1
        path[i], path[j] = path[j], path[i]
    end
    if not walk(following[id], following) then paths[id] = false; return end
    paths[id] = path
    return path
end

local badges = {}
local icon = "|TInterface\\AddOns\\" .. addon .. "\\Chain:12:12:0:0:64:64:0:64:0:64:255:226:166|t "
function chains.RefreshRows(contents, rows)
    if not ready then startIndex(); return end
    updateConnections()
    for row, badge in pairs(badges) do
        badge:Hide()
        if row.foreverDungeonMarker then row.foreverDungeonMarker:Hide() end
    end
    local resized
    for _, row in ipairs(rows) do
        local id = row.StorylineTexture and row.questID
        local path = id and pathFor(id)
        local edge = id and (row.TagText:IsShown() and row.TagText or row.StorylineTexture)
        local marker = id and (following[id] or chains.forks[id]) and chains.DungeonMarker(row, id, following, edge)
        if path or marker then
            local badge = badges[row]
            if not badge then
                badge = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                badge:SetTextColor(1, 0.92, 0.76)
                badges[row] = badge
            end
            if path then
                badge:SetPoint("RIGHT", marker or edge, "LEFT", -4, 0)
                badge:SetText(icon .. path.position .. "/" .. #path)
                badge:Show()
            end
            -- Stock redraws reset the RIGHT anchor and recalculate row height.
            -- Preserve room for objectives when a long title wraps another line.
            local title = row.Text
            local before = title:GetHeight()
            title:SetPoint("RIGHT", path and badge or marker, "LEFT", -5, 0)
            local delta = title:GetHeight() - before
            if delta ~= 0 then
                row:SetHeight(row:GetHeight() + delta)
                resized = true
            end
        end
    end
    if resized then contents:Layout() end
end

local function reward(id)
    -- Only query the live log for accepted quests, not future steps.
    if GetQuestLogRewardXP and (not C_QuestLog.IsOnQuest or C_QuestLog.IsOnQuest(id)) then
        local xp = GetQuestLogRewardXP(id)
        if xp and xp > 0 then return xp, false end
    end
    local support = db.Support and db.Support.Get("QuestXP")
    local entry = support and support.db and support.db[id]
    if entry and type(entry[2]) == "number" then return entry[2], true end
end

local panel, collapsed
local function makePanel(parent)
    panel = CreateFrame("Frame", nil, parent)
    panel:SetWidth(280)
    panel:SetPoint("TOPLEFT", QuestInfoSpacerFrame, "TOPLEFT", 0, -12)
    panel.rows = {}
    local header = CreateFrame("Button", nil, panel)
    header:SetPoint("TOPLEFT")
    header:SetSize(280, 24)
    header:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    panel.toggle = header:CreateTexture(nil, "ARTWORK")
    panel.toggle:SetSize(18, 18)
    panel.toggle:SetPoint("LEFT")
    panel.title = header:CreateFontString(nil, "OVERLAY", "QuestFontNormalSmall")
    panel.title:SetPoint("LEFT", 21, 0)
    panel.title:SetText("Quest Chain")
    panel.count = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    panel.count:SetPoint("RIGHT", -4, 0)
    panel.xp = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.xp:SetPoint("TOPLEFT", 21, -28)
    header:SetScript("OnClick", function()
        collapsed = not collapsed
        chains.RefreshDetails()
    end)
end

local function stepRow(i)
    local row = panel.rows[i]
    if not row then
        row = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row:SetJustifyH("LEFT")
        row.mark = panel:CreateTexture(nil, "ARTWORK")
        row.mark:SetSize(20, 20)
        row.mark:SetPoint("TOPRIGHT", row, "TOPLEFT", -1, 3)
        panel.rows[i] = row
    end
    return row
end

-- Only expand forks for the selected quest. Keep the cached list path linear.
local function detailPath(id)
    if ready then updateConnections() end
    local path = pathFor(id)
    if not ready then return end
    local root = path and path[1] or id
    if path then
        local branched = false
        for _, step in ipairs(path) do
            if chains.forks[step] then branched = true; break end
        end
        if not branched then return path end
    elseif not chains.forks[id] then
        return path
    end

    local tree, seen = { ambiguous = true, indent = {}, suggested = {} }, {}
    local function visit(step, depth, branchStart, suggested)
        while step and not seen[step] do
            seen[step] = true
            tree[#tree + 1] = step
            tree.indent[#tree] = math.min(depth, 6) * 12
            tree.suggested[#tree] = suggested
            suggested = nil
            if step == id then tree.position = #tree end
            local fork = chains.forks[step]
            if fork then
                local children = {}
                for child in pairs(fork) do children[#children + 1] = child end
                table.sort(children)
                for _, child in ipairs(children) do
                    visit(child, depth + 1, true, fork[child] == "suggested")
                end
                return
            end
            -- Nest the rest of each route under its first quest.
            if branchStart then depth, branchStart = depth + 1, false end
            step = following[step]
        end
    end
    visit(root, 0, false)
    return tree
end

local function populate(path)
    local light = QuestTextContrast and QuestTextContrast.UseLightText()
    local ink = light and 1 or 0.16
    panel.title:SetTextColor(ink, ink, ink)
    panel.count:SetTextColor(ink, ink, ink)
    panel.count:SetText(path.indent and (#path .. " quests") or (path.position .. " of " .. #path))
    panel.toggle:SetTexture(collapsed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
    panel.xp:Hide()
    for _, row in ipairs(panel.rows) do row:Hide(); row.mark:Hide() end
    if collapsed then return 24 end

    local total, estimate, missing = 0, false, path.ambiguous
    local completed = C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
    for i, id in ipairs(path) do
        local row = stepRow(i)
        local current = i == path.position
        local done = not current and completed(id)
        local name, level = Q.name(id), Q.questLevel(id)
        if not name or name == "" then name = "Quest #" .. id; missing = true end
        local prefix = level and level > 0 and ("[" .. level .. "] ") or ""
        local suggested = path.suggested and path.suggested[i]
        local suffix = current and " (this quest)" or (suggested and " (suggested pickup)" or "")
        row:SetText(prefix .. chains.DungeonStepIcon(id) .. name .. suffix)
        if current then
            row.mark:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
            row:SetTextColor(light and 1 or 0.35, light and 0.82 or 0.12, light and 0.25 or 0)
        else
            row.mark:SetTexture(done and "Interface\\Buttons\\UI-CheckBox-Check" or "Interface\\Buttons\\UI-CheckBox-Up")
            row:SetTextColor(ink, ink, ink, done and 0.7 or 1)
        end
        if not done and not missing then
            local xp, estimated = reward(id)
            if xp then total = total + xp else missing = true end
            estimate = estimate or estimated
        end
    end
    local y = 28
    if not missing and total > 0 then
        panel.xp:SetTextColor(ink, ink, ink)
        panel.xp:SetText("Remaining XP: " .. BreakUpLargeNumbers(total) .. (estimate and " (estimated)" or ""))
        panel.xp:Show()
        y = y + panel.xp:GetStringHeight() + 8
    end
    for i = 1, #path do
        local row = panel.rows[i]
        local indent = path.indent and path.indent[i] or 0
        row:SetWidth(255 - indent)
        row:SetPoint("TOPLEFT", panel, "TOPLEFT", 21 + indent, -y)
        row:Show(); row.mark:Show()
        y = y + math.max(16, row:GetStringHeight()) + 4
    end
    return y
end

function chains.RefreshDetails()
    local details = QuestMapFrame.DetailsFrame
    if not details or not details.questID or not details:IsVisible() then return end
    local contents = details.ScrollFrame.Contents
    if not QuestInfoSpacerFrame or QuestInfoSpacerFrame:GetParent() ~= contents then return end
    local path = detailPath(details.questID)
    if not path and not panel then return end
    if not panel then makePanel(contents) end
    local extra = 0
    if path then
        local height = populate(path)
        panel:SetHeight(height)
        extra = height + 18
    end
    panel:SetShown(path and true or false)
    -- Blizzard reserves the last part of the scroll child for pinned rewards.
    -- Always start from the stock rewards height, never the extended spacer.
    local rewards = details.RewardsFrameContainer.RewardsFrame
    QuestInfoSpacerFrame:SetHeight(rewards:GetHeight() + extra)
    details.ScrollFrame:UpdateScrollChildRect()
end

function chains.Install(frame, refreshList)
    onReady = function()
        refreshList()
        chains.RefreshDetails()
    end
    if type(QuestMapFrame_ShowQuestDetails) == "function" then
        hooksecurefunc("QuestMapFrame_ShowQuestDetails", chains.RefreshDetails)
    end
    frame:HookScript("OnShow", function() C_Timer.After(0, chains.RefreshDetails) end)
end
