-- Dimension gate for Figura avatars.
-- Shows model parts only in allowed dimensions (default: vanilla `minecraft:*`)
-- and hides them in dimensions from other namespaces (e.g. a mod's custom world).
--
--   local gate = require("thirdpartyscripts.dimension_gate").new{
--       parts = { "model.Bag", "model.Hoodie.Strings" },   -- paths under `models`
--       -- allow = { "minecraft" },        -- whitelist of namespaces (default)
--       -- deny  = { "soulbound", "turnbattle" },  -- blacklist; used when `allow` is not set
--       debug = true,                      -- prints the real dimension id on every change
--   }
--   gate:onChange(function(dimension, allowed) end)   -- optional
--
-- Not tested inside Figura itself; the logic is covered by tests/test.lua with mocks.
-- No `goto` here: Figura's Lua VM (luaj-co) crashes on it.

local M = {}

--- "minecraft:the_nether" -> "minecraft"; ids without ":" are treated as vanilla.
local function namespace_of(id)
    return tostring(id or ""):match("^([^:]+):") or "minecraft"
end
M.namespace_of = namespace_of

local function set_of(list)
    local set = {}
    for _, value in ipairs(list or {}) do set[value] = true end
    return set
end

local function resolve(path)
    local node = models
    for key in tostring(path):gmatch("[^%.]+") do
        if node == nil then return nil end
        local ok, child = pcall(function() return node[key] end)
        if not ok then return nil end
        node = child
    end
    return node
end

local Gate = {}
Gate.__index = Gate

function M.new(config)
    config = config or {}

    local gate = setmetatable({
        paths = config.parts or {},
        debug = config.debug and true or false,
        listeners = {},
        warned = {},
        dimension = nil,
        allowed = true,
    }, Gate)

    if config.allow ~= nil then
        gate.mode, gate.set = "allow", set_of(config.allow)
    elseif config.deny ~= nil then
        gate.mode, gate.set = "deny", set_of(config.deny)
    else
        gate.mode, gate.set = "allow", { minecraft = true }
    end

    if events ~= nil and events.TICK ~= nil then
        events.TICK:register(function() gate:update() end, "dimension_gate")
    end

    return gate
end

--- true if parts should be visible in the dimension with this id
function Gate:isAllowedIn(dimension_id)
    local ns = namespace_of(dimension_id)
    if self.mode == "allow" then
        return self.set[ns] == true
    end
    return self.set[ns] ~= true
end

function Gate:onChange(handler)
    self.listeners[#self.listeners + 1] = handler
end

function Gate:apply()
    for _, path in ipairs(self.paths) do
        local part = resolve(path)
        if part ~= nil and part.setVisible ~= nil then
            part:setVisible(self.allowed)
        elseif not self.warned[path] then
            self.warned[path] = true
            print("[dimension_gate] model part not found: " .. tostring(path))
        end
    end
end

--- reads the current dimension; applies visibility only when it changed
function Gate:update()
    if world == nil or world.getDimension == nil then return end
    local ok, dimension = pcall(world.getDimension)
    if not ok or dimension == nil then return end
    dimension = tostring(dimension)
    if dimension == self.dimension then return end

    self.dimension = dimension
    self.allowed = self:isAllowedIn(dimension)
    if self.debug then
        print("[dimension_gate] " .. dimension .. " -> " .. (self.allowed and "show" or "hide"))
    end

    self:apply()
    for _, handler in ipairs(self.listeners) do
        handler(dimension, self.allowed)
    end
end

return M
