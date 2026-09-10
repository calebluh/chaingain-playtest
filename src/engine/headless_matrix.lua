-- src/engine/headless_matrix.lua
-- Developer-only balance simulation. Run with:  lovec.exe . headless
local M = {}

function M.run()
    local BotRunner = require("src.engine.bot_runner")
    local SaveManager = require("src.engine.save_manager")
    local FranchiseTeams = require("src.data.franchise_teams")
    local FranchiseDecks = require("src.data.franchise_decks")
    local stakes = { "white", "red", "purple", "gold" }

    local function newBucket()
        return { runs = 0, wins = 0, losses = 0, fieldGoals = 0, fumbles = 0, interceptions = 0, trueTurnovers = 0 }
    end
    local function accumulate(b, s)
        b.runs = b.runs + s.totalRuns
        b.wins = b.wins + s.wins
        b.losses = b.losses + s.losses
        b.fieldGoals = b.fieldGoals + (s.fieldGoals or 0)
        b.fumbles = b.fumbles + (s.fumbles or 0)
        b.interceptions = b.interceptions + (s.interceptions or 0)
        b.trueTurnovers = b.trueTurnovers + (s.trueTurnovers or 0)
    end

    print("\n=== STARTING FULL MATRIX HEADLESS SIMULATION ===")
    local globalStats, dimTeams, dimSchemes, dimStakes = newBucket(), {}, {}, {}
    local totalCombos = #FranchiseTeams * #FranchiseDecks * #stakes

    for _, team in ipairs(FranchiseTeams) do
        dimTeams[team.id] = dimTeams[team.id] or newBucket()
        for _, arch in ipairs(FranchiseDecks) do
            dimSchemes[arch.id] = dimSchemes[arch.id] or newBucket()
            for _, stake in ipairs(stakes) do
                dimStakes[stake] = dimStakes[stake] or newBucket()
                BotRunner.testConfig = { team = team, archetype = arch, stakeTier = stake }
                local summary = BotRunner.runHeadlessSimulation(10)
                accumulate(globalStats, summary)
                accumulate(dimTeams[team.id], summary)
                accumulate(dimSchemes[arch.id], summary)
                accumulate(dimStakes[stake], summary)
            end
        end
    end

    local winRate = math.floor((globalStats.wins / math.max(1, globalStats.runs)) * 100)
    local trueTurnoverRate = math.floor((globalStats.trueTurnovers / math.max(1, globalStats.runs)) * 100)
    SaveManager.writeTelemetryLog("playtest_summary.json", { global = globalStats, teams = dimTeams, schemes = dimSchemes, stakes = dimStakes })

    print("\n--- MATRIX TELEMETRY RESULTS ---")
    print(string.format("Tested %d Combinations (%d Total Runs)", totalCombos, globalStats.runs))
    print("Touchdowns (Wins): " .. globalStats.wins)
    print("Field Goals: " .. globalStats.fieldGoals)
    print("Turnovers on Downs: " .. (globalStats.losses - globalStats.trueTurnovers))
    print("Fumbles/Picks: " .. (globalStats.fumbles + globalStats.interceptions))
    print("True Turnovers (Lost Drive): " .. globalStats.trueTurnovers)
    print("Overall Touchdown Rate: " .. winRate .. "%")
    print("True Turnover Rate: " .. trueTurnoverRate .. "%")
    print("==================================\n")
end

return M
