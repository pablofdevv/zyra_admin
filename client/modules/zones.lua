local PlayerPedId = PlayerPedId
local SetEntityInvincible = SetEntityInvincible
local SetPlayerCanDoDriveBy = SetPlayerCanDoDriveBy
local DisablePlayerFiring = DisablePlayerFiring
local PlayerId = PlayerId
local Wait = Wait

local zones = {}
local customZoneHandlers = {}

function SafeZone()
  local active = false

  return {
    onEnter = function()
      active = true

      local ped = PlayerPedId()
      SetEntityInvincible(ped, true)
      SetPlayerCanDoDriveBy(ped, true)
    end,

    onExit = function()
      active = false

      local ped = PlayerPedId()
      SetEntityInvincible(ped, false)
      SetPlayerCanDoDriveBy(ped, false)
    end,

    inside = function()
      if not active then
        return
      end

      local playerId = PlayerId()
      local ped = PlayerPedId()
      local playerVehicle = Zyra.cache.vehicle
      local collisionEntity = playerVehicle or ped

      SetEntityInvincible(ped, true)

      for _, targetPlayer in ipairs(GetActivePlayers()) do
        if targetPlayer ~= playerId then
          local targetPed = GetPlayerPed(targetPlayer)
          local targetVehicle = GetVehiclePedIsIn(targetPed, false)

          if targetVehicle > 0 then
            SetEntityNoCollisionEntity(targetVehicle, collisionEntity, true)
          else
            SetEntityNoCollisionEntity(targetPed, collisionEntity, true)
          end
        end
      end
    end
  }
end

RegisterNuiCallback("zones:get", function(data, callback)
  Zyra.callbackAsync("zones:get", false, function(result)
    if result == nil then
      callback({ zones = {}, customZoneHandlers = {} })
      return
    end

    callback(result)
  end)
end)

function CreateZone(data)
  local points = {}

  for _, point in ipairs(data.points) do
    points[#points + 1] = vector3(point[2], point[1], 0)
  end

  local zone = lib.zones.poly({
    points = points,
    thickness = data.height,
    id = data.id,
    debug = data.debug,
    name = data.name,
    customHandler = data.customHandler,
    metadata = data.metadata,
    height = data.height,
    rgba = data.rgba
  })

  local handler = data.customHandler and customZoneHandlers[data.customHandler]
  if handler then
    if handler.onEnter then
      zone.onEnter = function(payload)
        handler.onEnter(payload)
      end
    end

    if handler.onExit then
      zone.onExit = function(payload)
        handler.onExit(payload)
      end
    end

    if handler.inside then
      zone.inside = function(payload)
        handler.inside(payload)
      end
    end
  elseif data.metadata.type == "safezone" then
    local safeZone = SafeZone()

    zone.onEnter = function(payload)
      safeZone.onEnter(payload)
    end

    zone.onExit = function(payload)
      safeZone.onExit(payload)
    end

    zone.inside = function(payload)
      safeZone.inside(payload)
    end
  end

  zones[data.id] = zone
end

function RegisterZoneHandler(name, factory)
  local ok, handler = pcall(factory)
  if ok then
    customZoneHandlers[name] = {
      onEnter = handler.onEnter,
      onExit = handler.onExit,
      inside = handler.inside
    }
    return
  end

  Zyra.print.error("Error registering zone handler", name)
  Zyra.print.error(handler)
end

Zyra.registerNetEvent("zones:created", function(data)
  CreateZone(data)
end)

Zyra.registerNetEvent("zones:deleted", function(zoneId)
  local zone = zones[zoneId]
  if zone then
    zone:remove()
    zones[zoneId] = nil
  end
end)

Zyra.registerNetEvent("zones:updated", function(data)
  local zone = zones[data.id]
  if zone then
    zone:remove()
    zones[data.id] = nil
    CreateZone(data)
  end
end)

AddEventHandler("onClientResourceStart", function(resourceName)
  if resourceName ~= GetCurrentResourceName() then
    return
  end

  local currentZones = Zyra.callbackSync("zones:fetch", 500) or {}
  for _, zone in ipairs(currentZones) do
    CreateZone(zone)
  end
end)