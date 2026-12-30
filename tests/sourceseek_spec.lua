-- SourceSeekDB as an extra source on WoW: Forever, next to the fakes of the other libraries in
-- tests/wow.lua: vendors with their faction, stock and price, and drops the others do not know.

describe("SourceSeekDB", function()
    -- Area 12 is Elwynn Forest; area 1581 a dungeon, which has no map.
    local NPCS = {
        [30] = { "Brewer Ash", "H" },
        [50] = { "Forever Brewer", "A" },
        [51] = { "Lost Brewer", "AH", { [12] = { { 70, 80 } } } },
        [70] = { "Seek Brewer", "H", { [12] = { { 11, 12 }, { 13, 14 } }, [1581] = { { -1, -1 } } } },
        [71] = { "Dungeon Brewer", "AH", { [1581] = { { -1, -1 } } } },
        [80] = { "Kobold", nil, { [12] = { { 21, 22 } } } },
    }

    ---@param data {prices: table<number, table>?, drops: table<number, table>?, unconfirmed: table<number, true>?}
    local function fakeSeek(data)
        local seek = { Npc = {}, asked = 0 }
        function seek.Npc.name(id)
            return NPCS[id][1]
        end
        function seek.Npc.friendlyToFaction(id)
            return NPCS[id][2]
        end
        function seek:GetVendors(itemID)
            local list = {}
            for id in pairs(data.prices and data.prices[itemID] or {}) do
                list[#list + 1] = id
            end
            table.sort(list)
            return list
        end
        function seek:GetVendorPrice(itemID, npcID)
            self.asked = self.asked + 1
            return data.prices[itemID][npcID] or nil
        end
        function seek:GetSources(itemID)
            return data.drops and data.drops[itemID] or {}
        end
        function seek:GetSourceCoords(kind, id)
            return kind == "npc" and NPCS[id] and NPCS[id][3] or {}
        end
        function seek:GetUiMapId(area)
            return area == 12 and 1429 or nil
        end
        function seek:GetZoneName(area)
            return area == 1581 and "The Deadmines" or nil
        end
        function seek:IsUnconfirmed(itemID)
            return data.unconfirmed ~= nil and data.unconfirmed[itemID] ~= nil
        end
        return seek
    end

    local function price(copper, more)
        local row = { copper = copper, stack = 1, currencies = {}, items = {} }
        for key, value in pairs(more or {}) do
            row[key] = value
        end
        return row
    end

    local function login(data, opts)
        opts = opts or {}
        opts.foreverDB = opts.foreverDB == nil or opts.foreverDB
        opts.sourceSeek = fakeSeek(data)
        return NewClient(opts):login()
    end

    describe("vendors", function()
        it("adds those the others do not have, with place, faction and limited stock", function()
            local ns = login({ prices = { [951] = { [50] = price(100), [70] = price(100, { stock = 1 }) } } }).ns
            assert.same({ { npc = 50 }, { npc = 70, limited = true } }, ns.Data.recipes[201].vendors)
            assert.same({
                name = "Seek Brewer",
                side = "Horde",
                spawns = { { 1429, 11, 12 }, { 1429, 13, 14 } },
            }, ns.Data.npcs[70])
        end)

        it("fills in the faction, place and stock the others left open", function()
            local ns = login({ prices = { [951] = { [50] = price(100, { stock = 2 }), [51] = price(100) } } }).ns
            assert.same({ { npc = 50, limited = true }, { npc = 51 } }, ns.Data.recipes[201].vendors)
            assert.equal("Alliance", ns.Data.npcs[50].side)
            assert.same({ { 1429, 70, 80 } }, ns.Data.npcs[51].spawns)
            assert.is_nil(ns.Data.npcs[51].side, "both factions")
        end)

        it("makes a recipe findable that had no vendor with a place", function()
            local ns = login({ prices = { [954] = { [51] = price(100) } } }).ns
            assert.same({ { npc = 51 } }, ns.Data.recipes[204].vendors)
            assert.is_nil(ns.Data.others[204])
        end)

        it("adds to ProfessionDB's recipes as well", function()
            local ns = login(
                { prices = { [950] = { [70] = price(100) } } },
                { professionDB = true, itemDB = true, foreverDB = false }
            ).ns
            assert.same({ { npc = 30 }, { npc = 70 } }, ns.Data.recipes[200].vendors)
        end)

        it("leaves out one without a place, without a known price, or of an unconfirmed item", function()
            local ns = login({ prices = { [951] = { [71] = price(100), [70] = false } } }).ns
            assert.same({ { npc = 50 } }, ns.Data.recipes[201].vendors)
            ns = login({ prices = { [951] = { [70] = price(100) } }, unconfirmed = { [951] = true } }).ns
            assert.same({ { npc = 50 } }, ns.Data.recipes[201].vendors)
        end)

        it("leaves Cooking to the addon's own data", function()
            local ns = NewClient():login().ns
            local before = ns.Data.recipes[100].vendors
            local item = ns.Data.recipes[100].item
            ns = login({ prices = { [item] = { [70] = price(100) } } }).ns
            assert.same(before, ns.Data.recipes[100].vendors)
        end)
    end)

    describe("prices", function()
        it("gives the lowest, per item, when nothing else knows", function()
            local data = { prices = { [951] = { [50] = price(500), [70] = price(400, { stack = 5 }) } } }
            assert.equal(80, login(data).ns.VendorPrice(951))
            assert.equal(5, login(data, { auctionator = { vendor = { [951] = 5 } } }).ns.VendorPrice(951))
        end)

        it("does not count what costs more than money", function()
            local token = price(0, { items = { { 1, 2 } } })
            local badge = price(10, { currencies = { { 1, 2 } } })
            local ns = login({ prices = { [951] = { [50] = token, [70] = badge } } }).ns
            assert.is_nil(ns.VendorPrice(951))
        end)

        it("says whether a vendor always has an item", function()
            local ns = login({
                prices = { [500] = { [70] = price(5) }, [510] = { [70] = price(5, { stock = 3 }) } },
            }).ns
            assert.is_true(ns.VendorSold(500))
            assert.is_false(ns.VendorSold(510))
        end)

        it("asks once per item", function()
            local client = login({ prices = { [500] = { [70] = price(5) } } })
            client.ns.VendorPrice(500)
            local asked = SourceSeekDB.asked
            client.ns.VendorPrice(500)
            client.ns.VendorSold(500)
            assert.equal(asked, SourceSeekDB.asked)
        end)
    end)

    describe("drops", function()
        local function drop(name, chance, count, more)
            local row =
                { name = name, chance = chance, count = count, category = "drop", kind = "npc", id = 99, zones = {} }
            for key, value in pairs(more or {}) do
                row[key] = value
            end
            return row
        end

        it("fills in what the built-in library does not know", function()
            local drops = {
                drop("Boss", 12.5, 40, { zones = { 1581 } }),
                drop("Kobold", 0.8, 9, { id = 80, zones = { 12 } }),
                drop("Old Chest", 0.5, 5, { category = "container", kind = "object" }),
            }
            assert.same({
                "Item 956",
                "Where it comes from",
                "  Boss | The Deadmines, 12.5%",
                "  Kobold | Elwynn Forest 21.0, 22.0, 0.80%",
                "  Old Chest | 0.50%",
            }, login({ drops = { [956] = drops } }):hover(956))
        end)

        it("leaves the built-in library's own answer alone", function()
            local lines = login({ drops = { [953] = { drop("Boss", 90, 40) } } }):hover(953)
            assert.equal("  Edwin | Deadmines, 12.5%", lines[3])
        end)

        it("leaves out a drop seen once or twice, unless there is nothing better", function()
            local lucky, solid = drop("Lucky", 50, 1), drop("Solid", 2, 30)
            assert.same(
                { "Item 956", "Where it comes from", "  Solid | 2.0%" },
                login({ drops = { [956] = { lucky, solid } } }):hover(956)
            )
            assert.same(
                { "Item 956", "Where it comes from", "  Lucky | 50.0%" },
                login({ drops = { [956] = { lucky } } }):hover(956)
            )
        end)

        it("leaves out what nobody saw in Forever, and other ways to get it", function()
            local rows = {
                drop("Rumour", nil, nil, { unverified = true }),
                drop("Leftover", 5, 9, { unconfirmed = true }),
                drop("Brewer", nil, nil, { category = "vendor" }),
            }
            assert.same({ "Item 956" }, login({ drops = { [956] = rows } }):hover(956))
        end)

        it("says so when many creatures drop it", function()
            local rows = {}
            for i = 1, 21 do
                rows[i] = drop("Mob " .. i, 1, 9)
            end
            local client = login({ drops = { [956] = rows } })
            client.ns.db.max = 2
            assert.same(
                { "Item 956", "Where it comes from", "  World drop, the best chances:", "  Mob 1 | 1.0%" },
                client:hover(956)
            )
        end)
    end)

    it("is not used on Classic Era", function()
        local ns = login({ prices = { [500] = { [70] = price(5) } } }, { era = true }).ns
        assert.is_nil(ns.VendorPrice(500))
    end)
end)
