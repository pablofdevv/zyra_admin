local nativeSetNuiFocus = SetNuiFocus
local pendingCallbacks = {}
local callbackCooldowns = {}
local callbackTimeout = 30000.0

function SetNuiFocus(hasFocus, hasCursor)
  nativeSetNuiFocus(hasFocus, hasCursor)
  FetchNui("hasCursor", hasCursor)
end

function FetchNui(action, data)
  SendNuiMessage(json.encode({
    action = action,
    data = data
  }))
end

Zyra.cache = {
  resource = GetCurrentResourceName(),
  playerId = PlayerId(),
  serverId = GetPlayerServerId(PlayerId()),
  ped = PlayerPedId(),
  vehicle = false,
  coords = vector4(0, 0, 0, 0)
}

Zyra.inventory = Zyra.require("bridge.shared.inventory")
Zyra.fuel = require("bridge.client.fuel")
Zyra.player = require("bridge.client.player")

local keyLabels = {
  b_100 = "LMB",
  b_101 = "RMB",
  b_102 = "MMB",
  b_103 = "Mouse.ExtraBtn1",
  b_104 = "Mouse.ExtraBtn2",
  b_105 = "Mouse.ExtraBtn3",
  b_106 = "Mouse.ExtraBtn4",
  b_107 = "Mouse.ExtraBtn5",
  b_108 = "Mouse.ExtraBtn6",
  b_109 = "Mouse.ExtraBtn7",
  b_110 = "Mouse.ExtraBtn8",
  b_115 = "MouseWheel.Up",
  b_116 = "MouseWheel.Down",
  b_130 = "NumSubstract",
  b_131 = "NumAdd",
  b_134 = "Num Multiplication",
  b_135 = "Num Enter",
  b_137 = "Num1",
  b_138 = "Num2",
  b_139 = "Num3",
  b_140 = "Num4",
  b_141 = "Num5",
  b_142 = "Num6",
  b_143 = "Num7",
  b_144 = "Num8",
  b_145 = "Num9",
  b_170 = "F1",
  b_171 = "F2",
  b_172 = "F3",
  b_173 = "F4",
  b_174 = "F5",
  b_175 = "F6",
  b_176 = "F7",
  b_177 = "F8",
  b_178 = "F9",
  b_179 = "F10",
  b_180 = "F11",
  b_181 = "F12",
  b_182 = "F13",
  b_183 = "F14",
  b_184 = "F15",
  b_185 = "F16",
  b_186 = "F17",
  b_187 = "F18",
  b_188 = "F19",
  b_189 = "F20",
  b_190 = "F21",
  b_191 = "F22",
  b_192 = "F23",
  b_193 = "F24",
  b_194 = "Arrow Up",
  b_195 = "Arrow Down",
  b_196 = "Arrow Left",
  b_197 = "Arrow Right",
  b_198 = "Delete",
  b_199 = "Escape",
  b_200 = "Insert",
  b_201 = "End",
  b_210 = "Delete",
  b_211 = "Insert",
  b_212 = "End",
  b_1000 = "Shift",
  b_1002 = "Tab",
  b_1003 = "Enter",
  b_1004 = "Backspace",
  b_1008 = "Home",
  b_1009 = "PageUp",
  b_1010 = "PageDown",
  b_1012 = "CapsLock",
  b_1013 = "Control",
  b_1014 = "Right Control",
  b_1015 = "Alt",
  b_1055 = "Home",
  b_1056 = "PageUp",
  b_2000 = "Space"
}

local keybindPrototype = {
  disabled = false,
  isPressed = false,
  defaultKey = "",
  defaultMapper = "keyboard"
}

function keybindPrototype:__index(key)
  if key == "currentKey" then
    return self:getCurrentKey()
  end

  return keybindPrototype[key]
end

function keybindPrototype:getCurrentKey()
  return GetControlInstructionalButton(0, self.hash, true):sub(3)
end

function keybindPrototype:getCurrentKeyLabel()
  local control = GetControlInstructionalButton(0, self.hash, true)
  return keyLabels[control] or control
end

function keybindPrototype:isControlPressed()
  return self.isPressed
end

function keybindPrototype:disable(disabled)
  self.disabled = disabled
end

function Zyra.addKeybind(keybind)
  keybind.hash = joaat("+" .. keybind.name) | 2147483648
  setmetatable(keybind, keybindPrototype)

  RegisterCommand("+" .. keybind.name, function()
    if keybind.disabled or IsPauseMenuActive() then
      return
    end

    keybind.isPressed = true

    if keybind.onPressed then
      keybind:onPressed()
    end
  end, false)

  RegisterCommand("-" .. keybind.name, function()
    if keybind.disabled or IsPauseMenuActive() then
      return
    end

    keybind.isPressed = false

    if keybind.onReleased then
      keybind:onReleased()
    end
  end, false)

  RegisterKeyMapping("+" .. keybind.name, keybind.description, keybind.defaultMapper, keybind.defaultKey)

  if keybind.secondaryKey then
    RegisterKeyMapping("~!+" .. keybind.name, keybind.description, keybind.secondaryMapper or keybind.defaultMapper, keybind.secondaryKey)
  end

  SetTimeout(500, function()
    TriggerEvent("chat:removeSuggestion", ("/+%s"):format(keybind.name))
    TriggerEvent("chat:removeSuggestion", ("/-%s"):format(keybind.name))
  end)

  return keybind
end

function Zyra.registerNetEvent(eventName, callback)
  RegisterNetEvent("zyra_admin:client:" .. eventName, callback)
end

function Zyra.registerNetEventStrict(eventName, callback)
  RegisterNetEvent("zyra_admin:client:" .. eventName, function(...)
    if source ~= 65535 and source ~= 0 then
      return
    end

    callback(...)
  end)
end

function Zyra.addEventHandler(eventName, callback)
  AddEventHandler("zyra_admin:client:" .. eventName, callback)
end

function Zyra.triggerServerEvent(eventName, ...)
  TriggerServerEvent("zyra_admin:server:" .. eventName, ...)
end

function Zyra.triggerServerEventLatent(eventName, bps, ...)
  TriggerLatentServerEvent("zyra_admin:server:" .. eventName, bps or 10000.0, ...)
end

Zyra.notify = require("bridge.client.notify").notify

function Zyra.getNearbyPlayers(radius, includeSelf, useServerIds, sorted)
  local nearbyPlayers = {}
  local sortablePlayers = {}
  local currentPlayer = Zyra.cache.playerId
  local currentCoords = GetEntityCoords(Zyra.cache.ped)
  local activePlayers = GetActivePlayers()

  for index = 1, #activePlayers do
    local player = activePlayers[index]

    if includeSelf or player ~= currentPlayer then
      local playerCoords = GetEntityCoords(GetPlayerPed(player))
      local distance = #(playerCoords - currentCoords)

      if radius >= distance then
        local id = useServerIds and GetPlayerServerId(player) or player

        if sorted then
          sortablePlayers[#sortablePlayers + 1] = { id = id, distance = distance }
        else
          nearbyPlayers[#nearbyPlayers + 1] = id
        end
      end
    end
  end

  if sorted and #sortablePlayers > 0 then
    table.sort(sortablePlayers, function(left, right)
      return left.distance < right.distance
    end)

    for index = 1, #sortablePlayers do
      nearbyPlayers[index] = sortablePlayers[index].id
    end
  end

  return nearbyPlayers
end

function Zyra.getNearestVehicle(coords, radius, includeCurrentVehicle)
  coords = coords or GetEntityCoords(PlayerPedId())
  radius = radius or 2.0

  local closestVehicle = nil
  local closestCoords = nil

  for _, vehicle in ipairs(GetGamePool("CVehicle")) do
    local skipCurrentVehicle = lib.context ~= "server" and Zyra.cache.vehicle and vehicle == Zyra.cache.vehicle and not includeCurrentVehicle

    if not skipCurrentVehicle then
      local vehicleCoords = GetEntityCoords(vehicle)
      local distance = #(vec3(coords.x, coords.y, coords.z) - vehicleCoords)

      if radius > distance then
        radius = distance
        closestVehicle = vehicle
        closestCoords = vehicleCoords
      end
    end
  end

  return closestVehicle, closestCoords
end

function Zyra.getNearbyVehicles(coords, radius, includeCurrentVehicle)
  radius = radius or 2.0

  local vehicles = {}

  for _, vehicle in ipairs(GetGamePool("CVehicle")) do
    local skipCurrentVehicle = lib.context ~= "server" and Zyra.cache.vehicle and vehicle == Zyra.cache.vehicle and not includeCurrentVehicle

    if not skipCurrentVehicle then
      local vehicleCoords = GetEntityCoords(vehicle)
      local distance = #(coords - vehicleCoords)

      if radius > distance then
        vehicles[#vehicles + 1] = {
          vehicle = vehicle,
          coords = vehicleCoords
        }
      end
    end
  end

  return vehicles
end

Zyra.registerNetEvent("notify", function(data)
  Zyra.notify(data.title, data.description, data.duration, data.type)
end)

function Zyra.registerNuiServerCallback(name, timeout, afterCallback)
  RegisterNuiCallback(name, function(data, callback)
    Zyra.callbackAsync(name, timeout or false, function(result)
      callback(result or false)

      if afterCallback then
        afterCallback(result)
      end
    end, data)
  end)
end

function Zyra.listenForServerNuiEvent(name, handler)
  Zyra.registerNetEvent(name, function(data)
    if handler then
      return handler(data)
    end

    FetchNui(name, data)
  end)
end

function Zyra.registerNuiServer(name, latent, bps)
  RegisterNuiCallback(name, function(data, callback)
    callback(true)

    if latent then
      TriggerLatentServerEvent("zyra_admin:server:" .. name, bps or 25000, data)
    else
      TriggerServerEvent("zyra_admin:server:" .. name, data)
    end
  end)
end

CFX.RegisterNetEvent("zyra_admin_callback_result", function(requestId, ...)
  if source == "" then
    return
  end

  if source ~= 0 and source ~= 65535 then
    return
  end

  local callback = pendingCallbacks[requestId]
  if not callback then
    return
  end

  pendingCallbacks[requestId] = nil
  callback(...)
end)

local function isCallbackAllowed(name, cooldown)
  if type(cooldown) == "number" and cooldown > 0 then
    local now = GetGameTimer()
    local nextAllowed = callbackCooldowns[name] or 0

    if now < nextAllowed then
      return false
    end

    callbackCooldowns[name] = now + cooldown
  end

  return true
end

local function callServerCallback(name, cooldown, callback, ...)
  if not isCallbackAllowed(name, cooldown) then
    if callback then
      callback(false)
    end

    return false
  end

  local requestId
  repeat
    requestId = ("%s:%s"):format(name, math.random(0, 100000))
  until not pendingCallbacks[requestId]

  local promiseObject = not callback and promise.new()

  pendingCallbacks[requestId] = function(...)
    local result = table.pack(...)

    if promiseObject then
      return promiseObject:resolve(result)
    end

    if callback then
      callback(table.unpack(result, 1, result.n))
    end
  end

  SetTimeout(callbackTimeout, function()
    local timeoutCallback = pendingCallbacks[requestId]
    if not timeoutCallback then
      return
    end

    pendingCallbacks[requestId] = nil
    timeoutCallback(false)
  end)

  TriggerServerEvent("zyra_admin_cb:server:" .. name, requestId, ...)

  if promiseObject then
    local result = Citizen.Await(promiseObject)
    return table.unpack(result, 1, result.n)
  end
end

function Zyra.callbackAsync(name, cooldown, callback, ...)
  callServerCallback(name, cooldown, callback, ...)
end

function Zyra.callbackSync(name, cooldown, ...)
  return callServerCallback(name, cooldown, false, ...)
end

function Zyra.isModelValid(model)
  return IsModelValid(model) and IsModelInCdimage(model)
end

function Zyra.requestModel(model)
  local modelHash = type(model) == "number" and model or joaat(model)

  if HasModelLoaded(modelHash) then
    return modelHash
  end

  RequestModel(modelHash)

  repeat
    Wait(0)
  until HasModelLoaded(modelHash)

  return modelHash
end

function Zyra.isAnimDictValid(dict)
  return DoesAnimDictExist(dict)
end

function Zyra.requestAnimDict(dict)
  if HasAnimDictLoaded(dict) then
    return dict
  end

  RequestAnimDict(dict)

  repeat
    Wait(0)
  until HasAnimDictLoaded(dict)

  return dict
end

Zyra.raycast = {}

local function rotationToDirection(rotation)
  local pitch = math.rad(rotation.x)
  local yaw = math.rad(rotation.z)
  local cosPitch = math.cos(pitch)

  return vec3(-math.sin(yaw) * cosPitch, math.cos(yaw) * cosPitch, math.sin(pitch))
end

function Zyra.raycast.fromCoords(startCoords, endCoords, flags, ignoreEntity)
  local shapeTest = StartShapeTestLosProbe(
    startCoords.x,
    startCoords.y,
    startCoords.z,
    endCoords.x,
    endCoords.y,
    endCoords.z,
    flags or 511,
    ignoreEntity or cache.ped,
    4
  )

  while true do
    Wait(0)

    local status, hit, hitCoords, surfaceNormal, materialHash, entity = GetShapeTestResultIncludingMaterial(shapeTest)
    if status ~= 1 then
      return hit, entity, hitCoords, surfaceNormal, materialHash
    end
  end
end

function Zyra.raycast.getCameraDirection()
  return rotationToDirection(GetFinalRenderedCamRot(2))
end

function Zyra.raycast.fromCamera(flags, ignoreEntity, distance)
  flags = flags or 511
  ignoreEntity = ignoreEntity or 4
  distance = distance or 10

  local cameraCoords = GetFinalRenderedCamCoord()
  local targetCoords = cameraCoords + Zyra.raycast.getCameraDirection() * distance

  return Zyra.raycast.fromCoords(cameraCoords, targetCoords, flags, ignoreEntity)
end

require("bridge.client.functions")
Zyra.clothing = require("bridge.client.clothing")

local function getVehicleType(model)
  local modelHash = type(model) == "number" and model or joaat(model)

  if IsThisModelATrain(modelHash) then
    return "train"
  end

  if IsThisModelAPlane(modelHash) then
    return "plane"
  end

  if IsThisModelAHeli(modelHash) then
    return "heli"
  end

  if IsThisModelABicycle(modelHash) or IsThisModelAQuadbike(modelHash) or IsThisModelAnAmphibiousQuadbike(modelHash) or IsThisModelABike(modelHash) then
    return "bike"
  end

  if IsThisModelAJetski(modelHash) or IsThisModelABoat(modelHash) then
    return "boat"
  end

  return "automobile"
end

function Zyra.createVehicle(model)
  local vehicleType = getVehicleType(model)
  local networkId = Zyra.callbackSync("vehicle:create", false, model, vehicleType)

  if not networkId then
    return
  end

  local vehicle = NetworkGetEntityFromNetworkId(networkId)
  if not vehicle or not DoesEntityExist(vehicle) then
    return
  end

  local startedAt = GetGameTimer()

  while NetworkGetEntityOwner(vehicle) ~= PlayerId() do
    NetworkRequestControlOfEntity(vehicle)

    if GetGameTimer() - startedAt > 5000.0 then
      Zyra.print.error("Failed to request control of vehicle after 5 seconds")
      return vehicle
    end

    Wait(0)
  end

  return vehicle
end