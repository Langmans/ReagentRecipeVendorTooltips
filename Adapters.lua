local _, ns = ...

-- The addons and libraries that answer a question about an item, each behind an adapter in Adapters\
-- (RecipeHoundAdapter). The rest of the addon asks the list, never one of them, and the first with an
-- answer counts, in the .toc's order. LibAskAround-1.0 does the asking: one that breaks costs only its
-- own answer, which goes to the log.
--
-- Loading the recipes at login (Libraries.lua) is not such a question: there the sources add to
-- each other.

ns.Adapters = LibStub("LibAskAround-1.0"):New({
    ---@param adapter LibAskAroundAdapter
    ---@param question string
    ---@param message string
    onError = function(adapter, question, message)
        ns.Log("data", adapter.name .. " " .. question, message)
    end,
}) --[[@as LibAskAroundList]]

---What a vendor charges for an item, in copper, or nil when nothing knows.
---@param itemID number
---@return number?
function ns.VendorPrice(itemID)
    return (ns.Adapters:First("VendorPrice", itemID)) --[[@as number?]]
end

---What an item costs on the auction house, in copper, or nil.
---@param itemID number
---@return number?
function ns.AuctionPrice(itemID)
    return (ns.Adapters:First("AuctionPrice", itemID)) --[[@as number?]]
end

---Whether a vendor sells an item without a stock limit.
---@param itemID number
---@return boolean
function ns.VendorSold(itemID)
    return ns.Adapters:First("VendorSold", itemID) ~= nil
end
