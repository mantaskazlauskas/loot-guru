--------------------------------------------------------------------------------
-- LootGuru -- auction prices from Auctionator
--
-- Fills ns.AuctionPrice(link) -> copper for one, or nil. Only Auctionator's
-- public API (Auctionator.API.v1, the one it documents for other addons) is
-- used, looked up on every call: Auctionator may load after LootGuru, or not at
-- all, and no .toc dependency is needed. Its prices come from the player's own
-- auction house scans, so an item never scanned has none.
--
-- The API raises an error for bad arguments (Auctionator.API.ComposeError), and
-- a price lookup mustn't ever break looting: hence the pcall.
--------------------------------------------------------------------------------

local _, ns = ...

local CALLER = "LootGuru"  -- Auctionator wants the calling addon's name

local function API()
    local a = Auctionator
    return type(a) == "table" and type(a.API) == "table" and type(a.API.v1) == "table" and a.API.v1 or nil
end

function ns.HasAuctionPrices()
    local api = API()
    return api ~= nil and type(api.GetAuctionPriceByItemLink) == "function"
end

function ns.AuctionPrice(link)
    if type(link) ~= "string" or not ns.HasAuctionPrices() then return nil end
    local ok, price = pcall(API().GetAuctionPriceByItemLink, CALLER, link)
    if ok and type(price) == "number" and price > 0 then return price end
end
