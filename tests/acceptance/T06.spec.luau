-- Match rules. Module: src/shared/MatchRules.luau
local Rules = require("../../src/shared/MatchRules")

return {
	{
		"a new match is 8 minutes, 0 to 0, with no winner",
		function()
			local s = Rules.new()
			assert(s.timeLeft == 480 and s.scores.Red == 0 and s.scores.Blue == 0 and s.winner == nil)
		end,
	},
	{
		"pilot 5, bot 1, war machine 10",
		function()
			local s = Rules.new()
			Rules.recordKill(s, "Red", "Pilot")
			Rules.recordKill(s, "Red", "Bot")
			Rules.recordKill(s, "Red", "WarMachine")
			assert(s.scores.Red == 16, `{s.scores.Red}`)
		end,
	},
	{
		"reaching 300 wins at once and later kills are ignored",
		function()
			local s = Rules.new()
			for _ = 1, 30 do
				Rules.recordKill(s, "Blue", "WarMachine")
			end
			assert(s.winner == "Blue")
			Rules.recordKill(s, "Red", "Pilot")
			assert(s.scores.Red == 0)
		end,
	},
	{
		"time runs out: higher score wins, equal is a draw",
		function()
			local a = Rules.new()
			Rules.recordKill(a, "Red", "Bot")
			Rules.tick(a, 500)
			assert(a.timeLeft == 0 and a.winner == "Red")
			local b = Rules.new()
			Rules.tick(b, 480)
			assert(b.winner == "Draw")
		end,
	},
}
