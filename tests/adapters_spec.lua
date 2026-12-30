-- The addons and libraries that answer a question about an item (Adapters.lua): the first with an
-- answer counts, and one that breaks costs only its own answer.

describe("the data sources", function()
    local function Break()
        error("changed in an update")
    end

    ---A client with _DebugLog, its lines in client.log.
    ---@param opts table
    local function login(opts)
        local client = NewClient(opts)
        client.log = {}
        _G.DLAPI = {
            DebugLog = function(_, _, line)
                client.log[#client.log + 1] = line
            end,
        }
        return client:login()
    end

    ---@param log string[]
    ---@param text string
    ---@return number
    local function Count(log, text)
        local count = 0
        for _, line in ipairs(log) do
            if line:find(text, 1, true) then count = count + 1 end
        end
        return count
    end

    after_each(function()
        _G.DLAPI = nil
    end)

    it("that break leave the answer to the next one, and the log says it once", function()
        local client = login({ itemDB = true, auctionator = { vendor = { [900] = 77 }, auction = { [900] = 88 } } })
        local itemDB = LibStub.libs["LibItemDB-1.0"]
        itemDB.GetVendorBuyPrice, itemDB.GetPrice = Break, Break
        for _ = 1, 3 do
            assert.equal(77, client.ns.VendorPrice(900))
        end
        assert.equal(88, client.ns.AuctionPrice(900))
        assert.equal(1, Count(client.log, "ItemDB VendorPrice"))
        assert.equal(1, Count(client.log, "ItemDB AuctionPrice"))
        assert.equal(2, Count(client.log, "changed in an update"))
    end)

    it("that break do not break a tooltip, or the login", function()
        local broken = setmetatable({}, {
            __index = function()
                return Break
            end,
        })
        local client = login({ foreverDB = true, sourceSeek = broken })
        assert.truthy(client.ns.Data.recipes[200])
        for _, itemID in ipairs({ 501, 900, 951 }) do
            assert.equal("Item " .. itemID, client:hover(itemID)[1])
        end
        assert.equal(1, Count(client.log, "SourceSeekDB AddVendors"))
    end)
end)
