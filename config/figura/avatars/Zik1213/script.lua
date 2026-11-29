vanilla_model.PLAYER:setVisible(false)
nameplate.LIST:setText("Zik1213")
-- Demo: DreamWork std in a Figura avatar
local dreamwork = require("thirdpartyscripts.dreamwork")
local std = dreamwork.std

local q = std.Queue()
q:push("a"); q:push("b")
print("queue pop:", q:pop())

local data = std.json.decode('{"name":"figura","list":[1,2,3]}')
print("json:", data.name, #data.list)
print("encoded:", std.json.encode({ ok = true, n = 5 }))

print("version:", tostring(std.Version(1, 2, 3, "beta")))

local ev = std.Event("tick")
ev:attach(function(n) print("event got", n) end)
ev:call(42)

print("color:", std.color.toHex(std.color.fromRGB(255, 128, 0)))


-- Model tree: model.bbmodel is models.model, niko.bbmodel is models.niko,
-- thirdpartyscripts/model.bbmodel is models.thirdpartyscripts.model.
-- The CPM blink, mouth and sleeping animations are ported below onto the face planes
-- added to niko.bbmodel; hat, lightbulb and armor animations are not ported.
local parts = {
  niko = models.niko,
  zik = models.model,
  bag = models.thirdpartyscripts.model,
}

local defaults = {
  niko = true,
  zik = false,
  bag = false,
}

local function loadState(key)
  local stored = config:load(key)
  if stored == nil then
    return defaults[key]
  end
  return stored
end

-- Dimension gate: the Zik1213 model (models.model, model.bbmodel) is shown only in vanilla
-- dimensions (minecraft:*); in dimensions of other mods (soulbound, turnbattle, ...) it is hidden.
-- `debug = true` prints the real dimension id in chat on every change; set it to false when done.
local gate = require("thirdpartyscripts.dimension_gate").new {
  parts = {}, -- visibility is combined with the action wheel toggle below, not set by the gate
  debug = true,
}
local gated = { zik = true }

local visible = {}

-- final visibility = wheel toggle AND (dimension allowed, for gated models)
local function refresh(key)
  parts[key]:setVisible(visible[key] and (not gated[key] or gate.allowed))
end

for key in pairs(parts) do
  visible[key] = loadState(key)
  refresh(key)
end

gate:onChange(function()
  for key in pairs(gated) do
    refresh(key)
  end
end)

local function setModel(key, state)
  visible[key] = state
  refresh(key)
  config:save(key, state)
end

local page = action_wheel:newPage("Player models")

page:newAction()
  :setTitle("Niko")
  :setItem("minecraft:player_head")
  :setToggled(visible.niko)
  :setOnToggle(function(state)
    setModel("niko", state)
  end)

page:newAction()
  :setTitle("Zik1213")
  :setItem("minecraft:leather_chestplate")
  :setToggled(visible.zik)
  :setOnToggle(function(state)
    setModel("zik", state)
  end)

page:newAction()
  :setTitle("Bag")
  :setItem("minecraft:chest")
  :setToggled(visible.bag)
  :setOnToggle(function(state)
    setModel("bag", state)
  end)

action_wheel:setPage(page)

-- Face: niko.bbmodel body/head/face holds four coplanar planes (eyes_open, eyes_half,
-- eyes_close, mouth_open); exactly one eye state is visible at a time.
-- Port of the CPM v_global_EyesBlinking, g_MouthOpen and v_sleeping animations.
local face = models.niko.body.head.face
local eyes = {
  open = face.eyes_open,
  half = face.eyes_half,
  close = face.eyes_close,
}
local mouth = face.mouth_open

local function setEyes(state)
  for key, part in pairs(eyes) do
    part:setVisible(key == state)
  end
end

setEyes("open")
mouth:setVisible(false)

local blinkWait = math.random(60, 160)
local blinkStep = 0 -- 0 idle, 1 half, 2 closed, 3 half again
local stepTicks = 0
local mouthTicks = 0

events.TICK:register(function()
  if player:getPose() == "SLEEPING" then
    setEyes("close")
    mouth:setVisible(false)
    blinkStep = 0
    return
  end

  if mouthTicks > 0 then
    mouthTicks = mouthTicks - 1
  end
  mouth:setVisible(mouthTicks > 0)

  if blinkStep == 0 then
    blinkWait = blinkWait - 1
    if blinkWait <= 0 then
      blinkStep = 1
      stepTicks = 2
      setEyes("half")
    end
    return
  end

  stepTicks = stepTicks - 1
  if stepTicks > 0 then
    return
  end
  if blinkStep == 1 then
    blinkStep = 2
    stepTicks = 2
    setEyes("close")
  elseif blinkStep == 2 then
    blinkStep = 3
    stepTicks = 2
    setEyes("half")
  else
    blinkStep = 0
    blinkWait = math.random(60, 160)
    setEyes("open")
  end
end)

events.CHAT_SEND_MESSAGE:register(function(message)
  mouthTicks = 10
  return message
end)

-- Mirror the vanilla player animation. The bbmodel groups carry vanilla-equivalent
-- pivots and hierarchy (head/arms/legs under body), so copying each vanilla part's
-- rotation reproduces walking, swinging, looking, crouching and swimming.
local mirror = {
  { models.niko.body, vanilla_model.BODY },
  { models.niko.body.head, vanilla_model.HEAD },
  { models.niko.body.left_arm, vanilla_model.LEFT_ARM },
  { models.niko.body.right_arm, vanilla_model.RIGHT_ARM },
  { models.niko.body.left_leg, vanilla_model.LEFT_LEG },
  { models.niko.body.right_leg, vanilla_model.RIGHT_LEG },
}

events.RENDER:register(function()
  for _, pair in ipairs(mirror) do
    pair[1]:setRot(pair[2]:getRot())
  end
end)
