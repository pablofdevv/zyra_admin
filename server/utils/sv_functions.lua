SetConvarReplicated("zyra_admin:dev", IsDev and "true" or "false")

exports("getFramework", function()
  return Framework
end)

local function safeExport(exportName, callback)
  exports(exportName, function(...)
    local ok, result = xpcall(callback, function(errorMessage)
      print(("ERROR DURING INTERNAL EXPORT CALLBACK %s"):format(exportName))
      Zyra.print.error(errorMessage)
    end, ...)

    if ok then
      return result
    end

    return false
  end)
end

function Zyra.notifyPlayer(playerSource, data)
  Zyra.triggerClientEvent("notify", tonumber(playerSource), data)
end

local uniqueIdCache = {}

function Zyra.getPlayerUniqueId(playerSource)
  local cacheKey = tostring(playerSource)
  if uniqueIdCache[cacheKey] then
    return uniqueIdCache[cacheKey]
  end

  local identifier = GetPlayerIdentifierByType(playerSource, "license2") or GetPlayerIdentifierByType(playerSource, "license")
  local uniqueId = string.strsplit(":", identifier)[1]

  uniqueIdCache[cacheKey] = uniqueId
  return uniqueId
end

function Zyra.triggerClientEvent(eventName, playerSource, ...)
  CFX.TriggerClientEvent("zyra_admin:client:" .. eventName, playerSource, ...)
end

function Zyra.triggerClientEventLatent(eventName, playerSource, bps, ...)
  CFX.TriggerLatentClientEvent("zyra_admin:client:" .. eventName, playerSource, bps or 25000.0, ...)
end

function Zyra.registerNetEvent(eventName, callback)
  CFX.RegisterNetEvent("zyra_admin:server:" .. eventName, callback)
end

function Zyra.addEventHandler(eventName, callback)
  CFX.AddEventHandler("zyra_admin:server:" .. eventName, callback)
end

local function packCallbackResult(ok, result, ...)
  if not ok then
    if result then
      print(([[
^1SCRIPT ERROR: %s^0
%s]]):format(result, Citizen.InvokeNative(3607903178, nil, 0, Citizen.ResultAsString()) or ""))
    end
    return false
  end

  return result, ...
end

function Zyra.registerServerCallback(callbackName, callback, latent, bps)
  CFX.RegisterNetEvent("zyra_admin_cb:server:" .. callbackName, function(requestId, ...)
    local playerSource = source

    if latent then
      CFX.TriggerLatentClientEvent(
        "zyra_admin_callback_result",
        playerSource,
        bps or 50000,
        requestId,
        packCallbackResult(pcall(callback, playerSource, ...))
      )
    else
      CFX.TriggerClientEvent(
        "zyra_admin_callback_result",
        playerSource,
        requestId,
        packCallbackResult(pcall(callback, playerSource, ...))
      )
    end
  end)
end

AddEventHandler("playerDropped", function()
  uniqueIdCache[tostring(source)] = nil
end)

require("bridge.server.voice")
require("bridge.server.events")
require("bridge.server.transactions")

Zyra.job = require("bridge.server.job")
Zyra.player = require("bridge.server.player")
Zyra.inventory = require("bridge.server.inventory")
Zyra.weather = require("bridge.server.weather")
Zyra.garage = require("bridge.server.garage")

exports("getZyra", function()
  return Zyra
end)