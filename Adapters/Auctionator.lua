local ADDON_NAME, ns = ...

-- Auctionator's public API: the prices of its last scan, and those it saw at vendors.

ns.Adapters:Add({
    key = "auctionator",
    name = "Auctionator",
    ---@return RecipeHoundAuctionatorAPI?
    Get = function()
        return Auctionator and Auctionator.API and Auctionator.API.v1
    end,
    ---@param api RecipeHoundAuctionatorAPI
    ---@param itemID number
    ---@return number?
    VendorPrice = function(api, itemID)
        return api.GetVendorPriceByItemID(ADDON_NAME, itemID)
    end,
    ---@param api RecipeHoundAuctionatorAPI
    ---@param itemID number
    ---@return number?
    AuctionPrice = function(api, itemID)
        return api.GetAuctionPriceByItemID(ADDON_NAME, itemID)
    end,
})
