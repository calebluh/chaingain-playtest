-- src/data/skill_tree_nodes.lua
-- MyPlayer Archetype Skill Tree.
-- Every drill in a branch grants the same small, stacking bonus; the capstone doubles the branch.
-- Layout jitter uses a fixed seed so the tree looks identical every session.
local nodes = {}
local nodeDict = {}

local function addNode(id, req, name, desc, cost, qType, color, x, y, branch, capstone)
    local n = { id = id, req = req, name = name, desc = desc, cost = cost, qType = qType, color = color, x = x, y = y, branch = branch, capstone = capstone or false }
    table.insert(nodes, n)
    nodeDict[id] = n
end

-- Center Node
addNode("rookie", nil, "Rookie Combine", "Welcome to the League. Unlock this to open the four position paths.", 0, "CORE", {1, 1, 1}, 0, 0, nil)

-- Branch effect definitions. `applies(playCard, gameState)` decides if the bonus is live this play.
local function isType(...)
    local set = {}
    for _, t in ipairs({...}) do set[t] = true end
    return function(pc) return pc and pc.type and set[pc.type] or false end
end
local function isLateDown(pc, gs) return gs and gs.down and gs.down >= 3 or false end

local quadrants = {
    QB = {
        color = {0.0, 0.58, 1.0},
        angleBase = -math.pi / 4, -- Top Right
        branches = {
            { name = "Field General", prefix = "IQ",   chips = 1, mult = 0,    label = "+1 YDS on Short & Medium Passes", applies = isType("Short Pass", "Medium Pass") },
            { name = "Scrambler",     prefix = "Legs", chips = 0, mult = 0.15, label = "+0.15 MTM on Run plays",           applies = isType("Run") },
            { name = "Gunslinger",    prefix = "Arm",  chips = 2, mult = 0,    label = "+2 YDS on Deep Passes",            applies = isType("Deep Pass") }
        }
    },
    RB = {
        color = {0.18, 0.72, 0.45},
        angleBase = math.pi / 4, -- Bottom Right
        branches = {
            { name = "Power Back", prefix = "Truck", chips = 1, mult = 0,   label = "+1 YDS on Run plays",                     applies = isType("Run") },
            { name = "Elusive",    prefix = "Juke",  chips = 0, mult = 0.1, label = "+0.1 MTM on Run plays",                   applies = isType("Run") },
            { name = "Receiving",  prefix = "Hands", chips = 1, mult = 0,   label = "+1 YDS on Short Passes & Play Action",    applies = isType("Short Pass", "Play Action") }
        }
    },
    WR = {
        color = {0.9, 0.2, 0.3},
        angleBase = 3 * math.pi / 4, -- Bottom Left
        branches = {
            { name = "Deep Threat",  prefix = "Burn", chips = 0, mult = 0.1, label = "+0.1 MTM on Deep Passes",        applies = isType("Deep Pass") },
            { name = "Route Runner", prefix = "Cut",  chips = 1, mult = 0,   label = "+1 YDS on Medium Passes",        applies = isType("Medium Pass") },
            { name = "Possession",   prefix = "Grip", chips = 1, mult = 0,   label = "+1 YDS on 3rd & 4th Down plays", applies = isLateDown }
        }
    },
    TE = {
        color = {1.0, 0.6, 0.0},
        angleBase = 5 * math.pi / 4, -- Top Left
        branches = {
            { name = "Blocking TE",      prefix = "Block",  chips = 1, mult = 0,   label = "+1 YDS on Run plays",                applies = isType("Run") },
            { name = "Security Blanket", prefix = "Safety", chips = 1, mult = 0,   label = "+1 YDS on Short Passes",             applies = isType("Short Pass") },
            { name = "Vertical Threat",  prefix = "Seam",   chips = 0, mult = 0.1, label = "+0.1 MTM on Medium & Deep Passes",   applies = isType("Medium Pass", "Deep Pass") }
        }
    }
}

-- Deterministic jitter (tiny LCG) so node positions never move between sessions
local seed = 20260910
local function jitter()
    seed = (seed * 1103515245 + 12345) % 2147483648
    return (seed / 2147483648) * 0.1 - 0.05
end

local rStep = 180
local nodesPerBranch = 8
local branchDefs = {}   -- branchKey -> def (for evaluation)

local quadOrder = { "QB", "RB", "WR", "TE" }
for _, qKey in ipairs(quadOrder) do
    local qData = quadrants[qKey]
    local branchAngles = { qData.angleBase - 0.25, qData.angleBase, qData.angleBase + 0.25 }

    local qRootId = "root_" .. qKey
    local qX = math.cos(qData.angleBase) * (rStep * 0.8)
    local qY = math.sin(qData.angleBase) * (rStep * 0.8)
    addNode(qRootId, "rookie", qKey .. " Fundamentals", "+1 YDS on every play. Opens the " .. qKey .. " drills.", 1, qKey, qData.color, qX, qY, "root_" .. qKey)
    branchDefs["root_" .. qKey] = { chips = 1, mult = 0, label = "+1 YDS on every play", applies = function() return true end, name = qKey .. " Fundamentals" }

    for bIdx, bData in ipairs(qData.branches) do
        local branchKey = qKey .. "_" .. bIdx
        branchDefs[branchKey] = bData
        local prevId = qRootId
        local angle = branchAngles[bIdx]

        for i = 1, nodesPerBranch do
            local id = qKey .. "_" .. bIdx .. "_" .. i
            local cost = math.ceil(i / 2)
            local name = bData.prefix .. " Drill " .. i
            local desc = bData.label .. " (stacks with every " .. bData.name .. " drill)."

            local radius = (rStep * 0.8) + (i * 120)
            local jitterAngle = angle + jitter()
            local x = math.cos(jitterAngle) * radius
            local y = math.sin(jitterAngle) * radius

            local isCap = (i == nodesPerBranch)
            if isCap then
                name = "CAPSTONE: " .. bData.name:upper()
                desc = "Mastery of the " .. bData.name .. " archetype. DOUBLES every " .. bData.name .. " drill bonus."
                cost = 5
            end

            addNode(id, prevId, name, desc, cost, qKey, qData.color, x, y, branchKey, isCap)
            prevId = id
        end
    end
end

local SkillTree = {
    list = nodes,
    dict = nodeDict,
    branches = branchDefs
}

-- Sum the bonuses for a set of unlocked node ids for the given play.
-- Returns bonusChips, bonusMult.
function SkillTree.getBonuses(unlockedIds, playCard, gameState)
    if not unlockedIds or #unlockedIds == 0 then return 0, 0 end
    local perBranch = {}
    local capped = {}
    for _, id in ipairs(unlockedIds) do
        local n = nodeDict[id]
        if n and n.branch then
            if n.capstone then
                capped[n.branch] = true
            else
                perBranch[n.branch] = (perBranch[n.branch] or 0) + 1
            end
        end
    end
    local chips, mult = 0, 0
    for branchKey, count in pairs(perBranch) do
        local def = branchDefs[branchKey]
        if def and def.applies(playCard, gameState) then
            local m = capped[branchKey] and 2 or 1
            chips = chips + def.chips * count * m
            mult = mult + def.mult * count * m
        end
    end
    return chips, mult
end

-- Human readable summary of everything unlocked (for the Player Editor)
function SkillTree.describeUnlocked(unlockedIds)
    local perBranch, capped = {}, {}
    for _, id in ipairs(unlockedIds or {}) do
        local n = nodeDict[id]
        if n and n.branch then
            if n.capstone then capped[n.branch] = true
            else perBranch[n.branch] = (perBranch[n.branch] or 0) + 1 end
        end
    end
    local lines = {}
    for branchKey, count in pairs(perBranch) do
        local def = branchDefs[branchKey]
        if def then
            local m = capped[branchKey] and 2 or 1
            local total = ""
            if def.chips > 0 then total = string.format("+%d YDS", def.chips * count * m) end
            if def.mult > 0 then total = total .. (total ~= "" and " " or "") .. string.format("+%.1f MTM", def.mult * count * m) end
            table.insert(lines, (def.name or branchKey) .. ": " .. total .. (capped[branchKey] and " (CAPSTONE)" or ""))
        end
    end
    table.sort(lines)
    return lines
end

return SkillTree
