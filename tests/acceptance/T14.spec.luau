-- Never grant a purchase twice, never lose one. Module: src/shared/Receipts.luau
-- process(ledger, receiptId, grant) -> "Granted" | "NotProcessedYet"
local Receipts = require("../../src/shared/Receipts")

return {
	{
		"the same receipt is granted only once",
		function()
			local ledger, grants = {}, 0
			local function grant()
				grants += 1
				return true
			end
			assert(Receipts.process(ledger, "a", grant) == "Granted")
			assert(Receipts.process(ledger, "a", grant) == "Granted")
			assert(grants == 1)
		end,
	},
	{
		"a failed or crashing grant can be retried",
		function()
			local ledger = {}
			assert(Receipts.process(ledger, "b", function()
				return false
			end) == "NotProcessedYet")
			assert(Receipts.process(ledger, "b", function()
				error("data store down")
			end) == "NotProcessedYet")
			assert(Receipts.process(ledger, "b", function()
				return true
			end) == "Granted")
		end,
	},
}
