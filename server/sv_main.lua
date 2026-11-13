xpcall(function()
  require("config.custom_functions.server")
end, function(errorMessage)
  Zyra.print.error("Error loading server custom functions")
  Zyra.print.error(errorMessage)
end)

require("config.commands.sv_commands")

xpcall(function()
  require("config.moderation")
end, function(errorMessage)
  Zyra.print.error("Error loading config/moderation.lua")
  Zyra.print.error(errorMessage)
end)

function HasPermission(playerSource, permission, notify, strict)
  return exports[Zyra.resourceName]:checkPermission(playerSource, permission, notify, strict)
end

function IsStaff(playerSource)
  return exports[Zyra.resourceName]:isStaff(playerSource)
end

Zyra.registerServerCallback("checkPermission", function(playerSource, permission, notify, strict)
  return HasPermission(playerSource, permission, notify, strict)
end)

local zoneCache = nil

Zyra.registerServerCallback("zones:fetch", function()
  if zoneCache then
    return zoneCache
  end

  local rows = MySQL.query.await("SELECT * FROM zyra_admin_zones")
  if not rows then
    return
  end

  for _, zone in ipairs(rows) do
    zone.points = json.decode(zone.points)
    zone.metadata = json.decode(zone.metadata)
    zone.rgba = json.decode(zone.rgba)
  end

  zoneCache = rows
  return rows
end, true, 10000.0)

Zyra.registerServerCallback("vehicle:create", function(playerSource, model, vehicleType)
  if not HasPermission(playerSource, "vehicles.spawn")
      and not HasPermission(playerSource, "vehicles.give")
      and not HasPermission(playerSource, "self.spawn_vehicle") then
    return
  end

  local ped = GetPlayerPed(playerSource)
  local coords = GetEntityCoords(ped)
  local vehicle = CreateVehicleServerSetter(model, vehicleType, coords.x, coords.y, coords.z, 0)

  if not vehicle then
    return
  end

  Wait(250)
  return NetworkGetNetworkIdFromEntity(vehicle)
end)

function ClearZoneCache()
  zoneCache = nil
end

exports("ClearZoneCache", ClearZoneCache)

for _, resourceName in ipairs(Config.force_resource_shutdowns) do
  if resourceName and type(resourceName) == "string" then
    if GetResourceState(resourceName) == "started" then
      StopResource(resourceName)
    end

    AddEventHandler("onResourceStart", function(startedResource)
      if startedResource == resourceName then
        StopResource(startedResource)
      end
    end)
  end
end

exports("getTeleports", function()
  local teleports = require("config.teleports")

  for _, teleport in ipairs(teleports.quick) do
    teleport.coords = {
      x = teleport.coords.x,
      y = teleport.coords.y,
      z = teleport.coords.z
    }
  end

  for _, teleport in ipairs(teleports.full) do
    teleport.coords = {
      x = teleport.coords.x,
      y = teleport.coords.y,
      z = teleport.coords.z
    }
  end

  return teleports
end)