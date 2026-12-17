local _, chains = ...
local scroll, zoneTitle, priorities, scrollToTop
local opened, queued

local function isStandardHeader(info)
    local classification = Enum.QuestClassification
    return info and info.isHeader
        and info.questClassification ~= classification.Campaign
        and info.questClassification ~= classification.Calling
end

local readyForTurnIn = C_QuestLog.ReadyForTurnIn or C_QuestLog.IsComplete
local summaries = {}
local summaryInset = 32 -- Leave the stock expand/collapse button clear.

local function countByHeader()
    -- Folded groups have no quest rows, so use the underlying log instead.
    local counts, group = {}, nil
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        if info and info.isHeader then
            group = nil
            if isStandardHeader(info) then
                group = { total = 0, ready = 0 }
                counts[info.questLogIndex] = group
            end
        elseif group and info and info.questID and not info.isHidden and not info.isTask then
            group.total = group.total + 1
            if readyForTurnIn(info.questID) then group.ready = group.ready + 1 end
        end
    end
    return counts
end

local function showSummary(header, group)
    local label = summaries[header]
    if not label then
        label = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        label:SetPoint("RIGHT", header, "RIGHT", -summaryInset, 0)
        label:SetTextColor(1, 0.92, 0.76)
        summaries[header] = label
    end
    local total = group.total == 1 and "1 quest" or group.total .. " quests"
    if group.ready > 0 then
        total = "|cff66ff66" .. group.ready .. " ready|r · " .. total
    end
    label:SetText(total)
    -- Reserve room for long zone names without changing the button's text.
    local title = header:GetFontString()
    if title then
        local available = header:GetWidth() - label:GetStringWidth() - summaryInset - 32
        if available > 0 and title:GetUnboundedStringWidth() > available then
            label.originalWidth = title:GetWidth()
            title:SetWidth(available)
        end
    end
    label:Show()
end

local function refreshList()
    if not scroll:IsVisible() then return end
    -- Blizzard reuses header buttons, including when switching to search results.
    for header, label in pairs(summaries) do
        label:Hide()
        if label.originalWidth then
            header:GetFontString():SetWidth(label.originalWidth)
            label.originalWidth = nil
        end
    end
    local contents = scroll.Contents
    local rows = contents:GetLayoutChildren()
    if chains and chains.RefreshRows then chains.RefreshRows(contents, rows) end
    if scroll.SearchBox:GetText() ~= "" then return end
    local counts = countByHeader()
    for _, row in ipairs(rows) do
        local group = counts[row.questLogIndex]
        if group and row.GetButtonType and row:GetButtonType() == QuestLogButtonTypes.Header then
            showSummary(row, group)
        end
    end
    if not priorities then return end

    local ordered, zoneRows = {}, {}
    local i, foundPriority = 1, false
    while i <= #rows do
        local header = rows[i]
        if header.GetButtonType and header:GetButtonType() == QuestLogButtonTypes.Header then
            local isCurrent = zoneTitle and header:GetText() == zoneTitle and #zoneRows == 0
            local group = isCurrent and zoneRows or ordered
            group[#group + 1] = header
            foundPriority = foundPriority or isCurrent

            local first = i + 1
            i = first
            -- Keep Blizzard order within each tier: turn-ins, starters, then the rest.
            while i <= #rows do
                local info = rows[i].info
                if not info or not info.header or info.header.questLogIndex ~= header.questLogIndex then break end
                i = i + 1
            end
            for tier = 1, 3 do
                for j = first, i - 1 do
                    if (priorities[rows[j].info.questID] or 3) == tier then
                        group[#group + 1] = rows[j]
                        if tier < 3 then foundPriority = true end
                    end
                end
            end
        else
            ordered[#ordered + 1] = header
            i = i + 1
        end
    end

    local changed
    for index = 1, #rows do
        local row = zoneRows[index] or ordered[index - #zoneRows]
        if row ~= rows[index] then changed = true end
    end
    if changed then
        -- Keep questLogIndex untouched. Consecutive visual indices let Blizzard
        -- scroll to a quest and find its neighboring rows as usual.
        for index, row in ipairs(zoneRows) do row.layoutIndex = index end
        for index, row in ipairs(ordered) do row.layoutIndex = #zoneRows + index end
        if zoneRows[1] then zoneRows[1].topPadding = 8 end
        contents:Layout()
    end
    if scrollToTop and foundPriority then
        scrollToTop = nil
        scroll:SetVerticalScroll(0)
    end
end

local function isWithinMap(child, parent)
    if not parent or parent.mapType < Enum.UIMapType.Zone then return false end
    while child and child.parentMapID and child.parentMapID > 0 do
        if child.parentMapID == parent.mapID then return true end
        if child.parentMapID == child.mapID then break end
        child = C_Map.GetMapInfo(child.parentMapID)
    end
    return false
end

local function makeTurnInMatcher(playerMapID, playerMap)
    local localPins
    return function(questID)
        if not playerMapID then return false end
        if not readyForTurnIn(questID) then return false end

        -- The quest-details panel passes true for the destination, not a travel waypoint.
        local destination = GetQuestUiMapID and GetQuestUiMapID(questID, true)
        if destination == playerMapID then return true end
        local destinationMap = destination and destination > 0 and C_Map.GetMapInfo(destination)
        if destinationMap and (isWithinMap(destinationMap, playerMap) or isWithinMap(playerMap, destinationMap)) then
            return true
        end

        if not localPins then
            localPins = {}
            local pins = C_QuestLog.GetQuestsOnMap and C_QuestLog.GetQuestsOnMap(playerMapID)
            for _, pin in ipairs(pins or {}) do
                if pin.questID and not pin.isQuestStart then
                    local pinMap = pin.mapID and pin.mapID ~= playerMapID and C_Map.GetMapInfo(pin.mapID)
                    if not pin.mapID or pin.mapID == playerMapID
                        or isWithinMap(pinMap, playerMap) or isWithinMap(playerMap, pinMap) then
                        localPins[pin.questID] = true
                    end
                end
            end
        end
        return localPins[questID] == true
    end
end

-- QuestieDB's ZoneDB supplies Lua source. Read only numeric mappings, as in ForeverErrands.
local areaMaps
local function makeStarterMatcher(mapID, mapInfo)
    local db = chains and chains.db
    if not mapInfo or not db or not db.Support then return end
    if not areaMaps then
        local zones = db.Support.Get("ZoneDB")
        local data = zones and zones.private
        if not data or type(data.areaIdToUiMapId) ~= "string" then return end
        areaMaps = {}
        local function loadPairs(source)
            for area, map in source:gmatch("%[(%d+)%]%s*=%s*(%d+)") do
                areaMaps[tonumber(area)] = tonumber(map)
            end
        end
        loadPairs(data.areaIdToUiMapId)
        loadPairs(data.areaIdToUiMapIdOverride or "")
    end

    local function hasLocalSpawn(source, ids)
        if not source or not ids then return false end
        for _, id in pairs(ids) do
            for area in pairs(source.Get(id, "spawns") or {}) do
                local map = areaMaps[area]
                if map == mapID then return true end
                local starterMap = map and map > 0 and C_Map.GetMapInfo(map)
                if starterMap and (isWithinMap(starterMap, mapInfo) or isWithinMap(mapInfo, starterMap)) then
                    return true
                end
            end
        end
        return false
    end

    return function(id)
        local starts = db.Quest.Exists(id) and db.Quest.Get(id, "startedBy")
        return starts and (hasLocalSpawn(db.Npc, starts[1]) or hasLocalSpawn(db.Object, starts[2]))
    end
end

local function scanZone(mapID, includeStarts)
    local mapInfo = mapID and C_Map.GetMapInfo(mapID)
    local realZone, zone = GetRealZoneText(), GetZoneText()
    local mapName = mapInfo and mapInfo.name
    local target, bestRank, header
    local headers, matches, matchedHeaders = {}, {}, {}
    local isLocalStart = includeStarts and makeStarterMatcher(mapID, mapInfo)
    local isLocalTurnIn = makeTurnInMatcher(mapID, mapInfo)

    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        if info and info.isHeader then
            header = nil
            if isStandardHeader(info) and info.title and info.title ~= "" then
                header = info
                headers[#headers + 1] = info
                local title = info.title
                local rank = (title == realZone and 1) or (title == zone and 2) or (title == mapName and 3)
                if rank and (not bestRank or rank < bestRank) then
                    target, bestRank = info, rank
                end
            end
        elseif header and info and info.questID and not info.isHidden and not info.isTask then
            local id = info.questID
            local tier = isLocalTurnIn(id) and 1 or (isLocalStart and isLocalStart(id) and 2)
            if tier then
                matches[id] = tier
                matchedHeaders[header] = true
            end
        end
    end

    return target, matches, headers, matchedHeaders
end

local function applyOpeningDefaults()
    local target, matches, headers, matchedHeaders = scanZone(C_Map.GetBestMapForUnit("player"), true)
    if target or next(matches) then
        zoneTitle, priorities, scrollToTop = target and target.title, matches, true
    end

    -- The stock log redraws after these API calls. Manual folding is left alone
    -- on subsequent redraws; only the visual order is maintained.
    for _, info in ipairs(headers) do
        if info == target or matchedHeaders[info] then
            if info.isCollapsed then ExpandQuestHeader(info.questLogIndex) end
        elseif not info.isCollapsed then
            CollapseQuestHeader(info.questLogIndex)
        end
    end
end

local function onListShown()
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = nil
        -- Let Blizzard finish opening the list or routing to a specific quest.
        if not scroll:IsVisible() or scroll.SearchBox:GetText() ~= "" then return end
        if not opened then
            opened = true
            applyOpeningDefaults()
        end
        refreshList()
    end)
end

local function install()
    local frame = QuestMapFrame
    local list = QuestScrollFrame
    if not (frame and list and list.Contents and list.SearchBox
        and type(QuestLogQuests_Update) == "function") then
        return false
    end
    scroll = list
    if chains and chains.Install then chains.Install(frame, refreshList) end

    hooksecurefunc("QuestLogQuests_Update", refreshList)
    frame:HookScript("OnHide", function()
        opened, zoneTitle, priorities, scrollToTop = nil, nil, nil, nil
    end)
    frame:HookScript("OnShow", onListShown)
    list:HookScript("OnShow", onListShown)
    if list:IsVisible() then onListShown() end
    return true
end

if not install() then
    local loader = CreateFrame("Frame")
    loader:RegisterEvent("ADDON_LOADED")
    loader:SetScript("OnEvent", function(self)
        if install() then self:UnregisterEvent("ADDON_LOADED") end
    end)
end
