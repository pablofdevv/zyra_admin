function noop(...)
end

if not lib.checkDependency("ox_lib", "3.32.1") then
  lib.print.error("ox_lib is outdated! You like are using the old archived version...")
  lib.print.error("New ox_lib repository: https://github.com/communityox/ox_lib")
end

CFX = {
  AddEventHandler = AddEventHandler,
  RegisterNetEvent = RegisterNetEvent,
  TriggerEvent = TriggerEvent
}

if IsDuplicityVersion() then
  CFX.TriggerLatentClientEvent = TriggerLatentClientEvent
  CFX.TriggerClientEvent = TriggerClientEvent
else
  CFX.TriggerServerEvent = TriggerServerEvent
  CFX.TriggerLatentServerEvent = TriggerLatentServerEvent
end

function ExportProvider(resourceName, exportName, callback)
  AddEventHandler(("__cfx_export_%s_%s"):format(resourceName, exportName), callback)
end

function HasExports(resourceName, exportName)
  return xpcall(function()
    return exports[resourceName][exportName] ~= nil
  end, noop)
end

IsDev = GetResourceMetadata(Zyra.resourceName, "zyra_dev", 0) == "true"
Config = LoadJson("config.config")
Locales = LoadJson("locales." .. Config.locales.lang)
Framework = require("bridge.framework")

QBCore = Framework.object
ESX = Framework.object
Ox = Framework.object
Custom = Framework.object

function onResourceStop(callback)
  AddEventHandler("onResourceStop", function(resourceName)
    if resourceName == GetCurrentResourceName() then
      callback()
    end
  end)
end

local function refreshFramework()
  Framework = require("bridge.framework")
  QBCore = Framework.object
  ESX = Framework.object
  Ox = Framework.object
  Custom = Framework.object
end

if IsDuplicityVersion() then
  AddEventHandler("QBCore:Server:UpdateObject", refreshFramework)
  AddEventHandler("QbxCore:Server:UpdateObject", refreshFramework)
  AddEventHandler("esx:getSharedObject", refreshFramework)
else
  AddEventHandler("esx:getSharedObject", refreshFramework)
  RegisterNetEvent("QBCore:Client:UpdateObject", refreshFramework)

  if Config.locales.github.enabled then
    RegisterNetEvent("zyra_admin:locales:refreshed", function(locales)
      Locales = locales
      FetchNui("locales_update", locales)
    end)
  end
end