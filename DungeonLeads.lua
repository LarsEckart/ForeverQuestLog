local _, chains = ...

-- Reviewed QuestieDB Forever milestones. zoneOrSort alone also labels town
-- conversations and deliveries (e.g. 1489/1490 before Leaders of the Fang).
local destination = {}
local function dungeon(name, ids)
    for _, id in ipairs(ids) do destination[id] = name end
end

dungeon("Ragefire Chasm", {5728})
dungeon("Ruins of Lordaeron", {92422, 95216})
dungeon("The Deadmines", {166, 214, 2040, 92753})
dungeon("Wailing Caverns", {914, 1491})
dungeon("The Stockade", {378, 391})
dungeon("Blackfathom Deeps", {1200, 1275, 6565})
dungeon("Gnomeregan", {2924, 2930, 2962})
dungeon("Razorfen Kraul", {1101, 79360, 96264})
dungeon("Scarlet Monastery", {1053, 1113, 1160, 1951, 78676, 79946, 79963})
dungeon("Razorfen Downs", {3525, 93604})
dungeon("Uldaman", {17, 704, 721, 722, 1139, 1956, 2200, 2201, 2202, 2204, 2240, 2284, 2339})
dungeon("Zul'Farrak", {2770, 2846, 2865, 2936, 2991, 3527, 80411})
dungeon("Maraudon", {7046, 93404})
dungeon("Sunken Temple", {1445, 1475, 3446, 3447, 3528, 4143, 4146, 8232, 8236, 8253, 8257, 8413, 8418, 8422, 8425, 9053})
dungeon("Blackrock Depths", {3802, 3907, 3981, 3982, 4001, 4003, 4024, 4063, 4082, 4126, 4132, 4134, 4136, 4241, 4263, 4264, 4282, 4322, 4341, 4342, 4362, 7201, 9015})
dungeon("Lower Blackrock Spire", {4903})
dungeon("Blackrock Spire", {4734, 4735, 4764, 4768, 4788, 4974, 4982, 5081, 5102, 5127, 6502, 6569, 6602, 8966, 8989, 8995})
dungeon("Scholomance", {4771, 5384, 5466, 5515, 7629, 7647, 8258, 8969, 8992, 97169, 97185})
dungeon("Stratholme", {5125, 5213, 5263, 5282, 5463, 5848, 6163, 8945, 8968, 8991, 84330})
dungeon("Dire Maul", {5526, 7462, 7488, 7489, 7631, 7643, 7877, 8948, 8949, 8950, 8967, 8990, 97182})
dungeon("Blackmaw Hold", {92065, 92343, 92344})
dungeon("City of Dalaran", {92457, 92458, 96984})
dungeon("Krol'dok Stronghold", {94968, 94972, 94975, 94982, 94983, 94984})
dungeon("Alcaz Prison", {95262, 95309, 95454, 96332, 96334, 96381})
dungeon("Excavation Site: Wetlands", {95646, 95647, 95682, 98815})
dungeon("The Drowned City", {95775, 95776, 95787, 95788})
dungeon("The Hall of Thanes", {96393})

local hasPortal = C_Texture.GetAtlasInfo("Dungeon")
local fallback = "Interface\\Icons\\Spell_Arcane_PortalStormWind"
local inlinePortal = hasPortal and "|A:Dungeon:14:14|a " or ("|T" .. fallback .. ":14:14|t ")

function chains.DungeonStepIcon(id)
    return destination[id] and inlinePortal or ""
end

-- Keep just the extra edges lost when the linear chain index stops at a fork.
local forks, cache = {}, {}
chains.forks = forks
function chains.RecordFork(id, first, other, suggested)
    local fork = forks[id] or {}
    forks[id] = fork
    if first then fork[first] = true end
    fork[other] = suggested and "suggested" or true
end

function chains.ResetLeadCache()
    cache = {}
end

local function nearest(id, following)
    if cache[id] ~= nil then return cache[id] end
    local seen, layer, distance = { [id] = true }, {id}, 0
    while #layer > 0 do
        local nextLayer, hits = {}, {}
        local function visit(child)
            if not child or seen[child] then return end
            seen[child] = true
            nextLayer[#nextLayer + 1] = child
            if destination[child] then hits[#hits + 1] = child end
        end
        for _, parent in ipairs(layer) do
            if forks[parent] then
                for child in pairs(forks[parent]) do visit(child) end
            else
                visit(following[parent])
            end
        end
        distance = distance + 1
        if #hits > 0 then
            table.sort(hits)
            hits.distance = distance
            cache[id] = hits
            return hits
        end
        layer = nextLayer
    end
    cache[id] = false
    return false
end

local function showLead(frame)
    local hits = frame.hits
    GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
    for _, id in ipairs(hits) do
        GameTooltip:AddLine("Leads to: " .. destination[id])
        GameTooltip:AddLine(chains.db.Quest.name(id) or ("Quest #" .. id), 1, 1, 1)
    end
    GameTooltip:AddLine(hits.distance == 1 and "1 step ahead" or hits.distance .. " steps ahead")
    GameTooltip:Show()
end

local function hideLead(frame)
    if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
end

function chains.DungeonMarker(row, id, following, edge)
    local hits = nearest(id, following)
    if not hits then return end
    local frame = row.foreverDungeonMarker
    if not frame then
        frame = CreateFrame("Frame", nil, row)
        row.foreverDungeonMarker = frame
        frame:SetSize(16, 16)
        -- Listen for hover only; clicks pass through to the quest row.
        frame:SetMouseMotionEnabled(true)
        frame:SetScript("OnEnter", showLead)
        frame:SetScript("OnLeave", hideLead)
        frame:SetScript("OnHide", hideLead)
        local portal = frame:CreateTexture(nil, "OVERLAY")
        portal:SetAllPoints()
        if hasPortal then
            portal:SetAtlas("Dungeon")
        else
            portal:SetTexture(fallback)
        end
    end
    frame.hits = hits
    frame:SetPoint("RIGHT", edge, "LEFT", -4, 0)
    frame:Show()
    return frame
end
