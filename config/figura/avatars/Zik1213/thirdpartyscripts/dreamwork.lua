-- DreamWork -> Figura port: compatibility facade (Lua 5.2 sandbox).
--
-- The modules under thirdpartyscripts/dreamwork/std/ are UNMODIFIED copies of the originals
-- from https://github.com/Pika-Software/dreamwork (GPL-3.0). They expect the
-- `dreamwork.std` environment that DreamWork's GMod-only loader.lua builds on
-- LuaJIT. This file rebuilds the small part of that environment they need
-- using only plain Lua 5.2, so nothing here touches FFI, `debug.*` (beyond what
-- is guarded), `setfenv` or any engine API.
--
-- Usage in a Figura script:
--     local dreamwork = require("thirdpartyscripts.dreamwork")
--     local std = dreamwork.std
--     local q = std.Queue()
--
-- License: GPL-3.0 (derivative of DreamWork), see LICENSE.

local G = _G or _ENV
-- Figura's `require` does not pass a usable module name in `...`, so the path of
-- this library is fixed. If you put it elsewhere, set before requiring:
--     DREAMWORK_PATH = "my.folder.dreamwork"
local base = rawget(G, "DREAMWORK_PATH")
if type(base) ~= "string" then base = "thirdpartyscripts.dreamwork" end

local existing = rawget(G, "dreamwork")
if type(existing) == "table" and existing.figura then
    return existing
end

local std = {}
local dreamwork = {
    Version = "0.1.0",
    License = "GPL-3.0",
    DevTeam = "Pika Software (Figura port)",
    figura = true,
    engine = {},
    std = std,
}
dreamwork.Prefix = "dreamwork@" .. dreamwork.Version

G.dreamwork = dreamwork

-- -------------------------------------------------------------------------
-- realm / basic globals
-- -------------------------------------------------------------------------
std._G = std
std.GAME_VERSION = 0
std.GAME_BRANCH = "figura"
std.LUA_VERSION = 5.2
std.LUA_REALM = "client"
std.LUA_MENU, std.LUA_CLIENT, std.LUA_SERVER = false, true, false

local rawtype, rawget_, rawset_ = type, rawget, rawset
local getmetatable_, setmetatable_ = getmetatable, setmetatable

std.setmetatable = setmetatable_
std.getmetatable = getmetatable_
std.pcall, std.xpcall = pcall, xpcall
std.tostring, std.tonumber = tostring, tonumber
std.select, std.next, std.pairs, std.ipairs = select, next, pairs, ipairs
std.assert = assert
std.unpack = table.unpack or unpack

-- -------------------------------------------------------------------------
-- raw
-- -------------------------------------------------------------------------
local raw = {
    type = rawtype,
    get = rawget_,
    set = rawset_,
    tonumber = tonumber,
    select = select,
    error = error,
    equal = rawequal,
    len = rawlen or function(t) return #t end,
    pairs = function(t) return next, t, nil end,
}
std.raw = raw

-- -------------------------------------------------------------------------
-- bit (bit32 on Lua 5.2; pure-arithmetic fallback otherwise)
-- -------------------------------------------------------------------------
local bit = {}
do
    local b32 = rawget_(G, "bit32")

    if rawtype(b32) == "table" and b32.band ~= nil then
        bit.band, bit.bor, bit.bxor, bit.bnot = b32.band, b32.bor, b32.bxor, b32.bnot
        bit.lshift, bit.rshift, bit.arshift = b32.lshift, b32.rshift, b32.arshift
    else
        local floor = math.floor
        local function tobits(x)
            x = floor(x) % 4294967296
            local t = {}
            for i = 1, 32 do t[i] = x % 2; x = (x - t[i]) / 2 end
            return t
        end
        local function frombits(t)
            local x = 0
            for i = 32, 1, -1 do x = x * 2 + t[i] end
            return x
        end
        local function fold(op)
            return function(a, ...)
                local ta = tobits(a)
                for n = 1, select("#", ...) do
                    local tb = tobits((select(n, ...)))
                    for i = 1, 32 do ta[i] = op(ta[i], tb[i]) end
                end
                return frombits(ta)
            end
        end
        bit.band = fold(function(x, y) return (x == 1 and y == 1) and 1 or 0 end)
        bit.bor = fold(function(x, y) return (x == 1 or y == 1) and 1 or 0 end)
        bit.bxor = fold(function(x, y) return (x ~= y) and 1 or 0 end)
        bit.bnot = function(a) return 4294967295 - (floor(a) % 4294967296) end
        bit.lshift = function(a, n) return (floor(a) * 2 ^ n) % 4294967296 end
        bit.rshift = function(a, n) return floor((floor(a) % 4294967296) / 2 ^ n) end
        bit.arshift = bit.rshift
    end

    --- value reduced to `bits` unsigned bits (default 32)
    bit.unsign = function(x, bits)
        local m = 2 ^ (bits or 32)
        return x % m
    end
end
std.bit = bit
raw.bit = bit

-- -------------------------------------------------------------------------
-- debug (only what the ported modules use, built on getmetatable)
-- -------------------------------------------------------------------------
local debug_ = {}
std.debug = debug_

function debug_.fempty() end

function debug_.getmetatable(value)
    return getmetatable_(value)
end

function debug_.setmetatable(value, mt)
    return setmetatable_(value, mt)
end

function debug_.getmetavalue(value, key)
    local mt = getmetatable_(value)
    if mt ~= nil and rawtype(mt) == "table" then
        return rawget_(mt, key)
    end
end

--- Lua 5.2 has no `newproxy`. "Private" classes (userdata objects in GMod)
--- become plain tables here: same metatable semantics, but fields are storable.
function debug_.newproxy(arg)
    local obj = {}
    if arg == true then
        setmetatable_(obj, {})
    elseif rawtype(arg) == "table" then
        setmetatable_(obj, getmetatable_(arg))
    end
    return obj
end

-- -------------------------------------------------------------------------
-- string / table / math extensions
-- -------------------------------------------------------------------------
local function copy(src)
    local dst = {}
    for k, v in pairs(src) do dst[k] = v end
    return dst
end

local string_ = copy(string)
std.string = string_

do
    local sformat, sgsub, srep, schar = string.format, string.gsub, string.rep, string.char

    -- `%p` (pointer) is not in Lua 5.2's string.format
    local function address(value)
        local t = rawtype(value)
        if t ~= "table" and t ~= "userdata" then
            return (tostring(value):match("0x%x+")) or "0x0"
        end

        local mt = getmetatable_(value)
        if mt == nil then
            return (tostring(value):match("0x%x+")) or "0x0"
        end

        -- strip the metatable so __tostring is bypassed
        local ok = pcall(setmetatable_, value, nil)
        if not ok then return "0x0" end
        local s = tostring(value)
        setmetatable_(value, mt)
        return (s:match("0x%x+")) or "0x0"
    end

    function string_.format(fmt, ...)
        if not string.find(fmt, "%p", 1, true) then
            return sformat(fmt, ...)
        end

        local pointer_args, index = {}, 0
        local fixed = sgsub(fmt, "%%([^%a%%]*)([%a%%])", function(flags, conv)
            if conv == "%" then return nil end
            index = index + 1
            if conv == "p" then
                pointer_args[index] = true
                return "%" .. flags .. "s"
            end
        end)

        local args = { ... }
        local n = select("#", ...)
        for i in pairs(pointer_args) do
            args[i] = address(args[i])
        end

        return sformat(fixed, std.unpack(args, 1, n))
    end

    function string_.byteRep(byte, count)
        return srep(schar(byte), count)
    end
end

local table_ = copy(table)
std.table = table_
table_.unpack = table.unpack or unpack

function table_.isSequential(tbl)
    local count = 0
    for _ in next, tbl do count = count + 1 end
    for i = 1, count do
        if rawget_(tbl, i) == nil then return false end
    end
    return true
end

local math_ = copy(math)
std.math = math_

function math_.lerp(frac, from, to)
    return from + (to - from) * frac
end

function math_.clamp(value, low, high)
    return math.min(math.max(value, low), high)
end

-- -------------------------------------------------------------------------
-- ascii (byte classifiers)
-- -------------------------------------------------------------------------
local ascii = {}
std.ascii = ascii

function ascii.isDigit(b) return b ~= nil and b >= 0x30 and b <= 0x39 end
function ascii.isUpper(b) return b ~= nil and b >= 0x41 and b <= 0x5A end
function ascii.isLower(b) return b ~= nil and b >= 0x61 and b <= 0x7A end
function ascii.isAlpha(b) return ascii.isUpper(b) or ascii.isLower(b) end
function ascii.isAlnum(b) return ascii.isDigit(b) or ascii.isAlpha(b) end
function ascii.isHexDigit(b)
    return ascii.isDigit(b) or (b ~= nil and ((b >= 0x41 and b <= 0x46) or (b >= 0x61 and b <= 0x66)))
end

-- -------------------------------------------------------------------------
-- gc / len / null / utf8 / bytepack(readHex8)
-- -------------------------------------------------------------------------
std.gc = {
    --- makes a table weak: `gc.setTableRules(t, weakKeys, weakValues)`
    setTableRules = function(tbl, weak_keys, weak_values)
        local mode = (weak_keys and "k" or "") .. (weak_values and "v" or "")
        local mt = getmetatable_(tbl)
        if mt == nil then
            setmetatable_(tbl, { __mode = mode })
        else
            mt.__mode = mode
        end
        return tbl
    end,
}

function std.len(value)
    return #value
end

std.null = setmetatable_({}, {
    __type = "Symbol",
    __tostring = function() return "null" end,
})

std.utf8 = {
    --- Unicode code point -> UTF-8 string
    encode = function(code)
        if code < 0x80 then
            return string.char(code)
        elseif code < 0x800 then
            return string.char(0xC0 + math.floor(code / 0x40), 0x80 + code % 0x40)
        elseif code < 0x10000 then
            return string.char(
                0xE0 + math.floor(code / 0x1000),
                0x80 + math.floor(code / 0x40) % 0x40,
                0x80 + code % 0x40
            )
        end

        return string.char(
            0xF0 + math.floor(code / 0x40000),
            0x80 + math.floor(code / 0x1000) % 0x40,
            0x80 + math.floor(code / 0x40) % 0x40,
            0x80 + code % 0x40
        )
    end,
}

do
    -- same table shape as bytepack.readHex8: two hex chars -> byte, otherwise nil
    local decode, cache = {}, {}
    for i = 0, 9 do decode[0x30 + i] = i end
    for i = 0, 5 do decode[0x41 + i] = 10 + i; decode[0x61 + i] = 10 + i end
    for hi, hv in pairs(decode) do
        for lo, lv in pairs(decode) do
            cache[hi * 256 + lo] = hv * 16 + lv
        end
    end

    std.bytepack = {
        readHex8 = function(uint8_1, uint8_2)
            return cache[uint8_1 * 256 + uint8_2]
        end,
    }
end

-- -------------------------------------------------------------------------
-- errors (provisional; richer error classes are installed after `class`)
-- -------------------------------------------------------------------------
function std.error(value, level)
    return error(value, level)
end

function std.errorf(fmt, ...)
    error(string_.format(fmt, ...), 2)
end

-- Number / Boolean / String are metatable markers in GMod's DreamWork
-- (it patches the metatables of primitives). They cannot be patched here,
-- so they are inert unique tables and metatable comparisons never match.
std.Number, std.Boolean, std.String = {}, {}, {}

-- -------------------------------------------------------------------------
-- module loading
-- -------------------------------------------------------------------------
local function load_module(path)
    return require(base .. ".std." .. path)
end

load_module("class")
local class = std.class

function std.isCallable(value)
    local t = rawtype(value)
    if t == "function" then return true end
    if t ~= "table" and t ~= "userdata" then return false end
    local mt = getmetatable_(value)
    return mt ~= nil and rawtype(mt) == "table" and rawtype(rawget_(mt, "__call")) == "function"
end

function std.isType(object, value)
    if std.isClass(value) then
        return class.isInherited(object, value)
    end

    return getmetatable_(object) == value
end

function std.type(value)
    local mt = getmetatable_(value)
    if mt ~= nil and rawtype(mt) == "table" then
        local name = rawget_(mt, "__type")
        if name ~= nil then return name end
    end

    return rawtype(value)
end

do -- error classes used by json
    local function error_class(name)
        local ErrorBase = class.base(name)

        function ErrorBase:__init(message, position)
            self.message, self.position = message, position
        end

        function ErrorBase:__tostring()
            if self.position ~= nil then
                return string_.format("%s: %s (at position %s)", name, tostring(self.message), tostring(self.position))
            end

            return string_.format("%s: %s", name, tostring(self.message))
        end

        return class.create(ErrorBase)
    end

    std.DecodeError = error_class("DecodeError")
    std.EncodeError = error_class("EncodeError")
end

do -- `Future` (async) is not ported; keep the name so dependants load
    local FutureBase = class.base("Future")

    function FutureBase:__init()
        error("Future is not available in the Figura port of DreamWork", 2)
    end

    std.Future = class.create(FutureBase)
end

do -- stand-ins for DreamWork's exception reporter and handler sandbox
    local function report(err)
        local text = tostring(err)
        local logger = rawget_(G, "print")
        if logger ~= nil then
            pcall(logger, "[dreamwork] " .. text)
        end
        return err
    end

    dreamwork.exceptions = {
        report = report,
        hide = std.debug.fempty,
        show = std.debug.fempty,
        isHiddenFunction = function() return false end,
        --- xpcall message handler: keeps the error value as is
        catch = function(err) return err end,
        --- protected call that reports errors instead of throwing them
        call = function(fn, ...)
            local ok, err = xpcall(fn, function(e) return e end, ...)
            if not ok then report(err) end
            return ok
        end,
    }

    -- handler ownership tracking is a no-op: there are no sandboxed packages here
    dreamwork.sandbox = { track = std.debug.fempty }
end

for _, name in ipairs {
    "types.stack",
    "types.queue",
    "types.node",
    "types.mixin",
    "types.event",
    "types.emitter",
    "types.hook",
    "types.version",
    "codec.json",
    "color",
} do
    load_module(name)
end

return dreamwork
