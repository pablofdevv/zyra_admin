-- Fast Native Localizations for NUI Module
local GetEntityCoords = GetEntityCoords
local PlayerPedId = PlayerPedId
local GetEntityHeading = GetEntityHeading
local GetClockHours = GetClockHours
local GetClockMinutes = GetClockMinutes
local GetWeatherTypeTransition = GetWeatherTypeTransition
local GetRainLevel = GetRainLevel
local math_floor = math.floor

local pedList = json.decode(LoadResourceFile(GetCurrentResourceName(), "config/constants/ped_list.json"))
PedHashes = {}

AddEventHandler("onClientResourceStart", function(resourceName)
  if resourceName ~= GetCurrentResourceName() then
    return
  end

  if Config.locales.github.enabled then
    Zyra.callbackAsync("locales:get", false, function(locales)
      Locales = locales
      FetchNui("locales_update", Locales)
    end)
  end

  for _, pedName in ipairs(pedList) do
    PedHashes[joaat(pedName)] = pedName
  end

  Wait(1500)
  FetchNui("setPedList", pedList)
end)

for _, callbackName in ipairs({
  "web:generateAuthToken",
  "audio:requestStream",
  "audio:stopStream",
  "getTurnServers",
  "external_chat:requestUrl",
  "getDiscordProfile",
  "user:getData",
  "user:update",
  "getPanelData",
  "staff:getDuty",
  "staff:toggleDuty",
  "staff:getGroups",
  "staff:getGroupsAndStaff",
  "staff:createGroup",
  "staff:updateGroup",
  "staff:deleteGroup",
  "staff:createMember",
  "staff:updateMember",
  "staff:removeMember",
  "staff:getStaffNames",
  "staff:getStaffTagConfig",
  "staff:updateStaffTagConfig",
  "transactions:getTransactions",
  "invalidateStatsCache",
  "getStatsPerformance",
  "getPlayerList",
  "getLatestPlayers",
  "getSteamProfile",
  "getServerStatistics",
  "getStatistics",
  "getPlayerStatsHistory",
  "dutyTracking:getOverview",
  "console:subscribe",
  "getPlayerCountChartData",
  "getMoneyTransactions",
  "getTransactionCharacterInfo",
  "getBans",
  "getWarnings",
  "getJail",
  "events:get",
  "events:createEvent",
  "events:delete",
  "blips:get",
  "blips:create",
  "blips:update",
  "blips:delete",
  "spectate:remote:start",
  "media:requestPresignedUrl",
  "map:getPlayerPositions",
  "map:getHeatmapData",
  "map:getPlayerHistory",
  "map:getPlayersWithHistory",
  "map:getVehicles",
  "resources:getResources",
  "avatar:get"
}) do
  Zyra.registerNuiServerCallback(callbackName)
end

for _, eventName in ipairs({
  "console:unsubscribe",
  "console:sendCommand",
  "spectate:remote:stop",
  "media:deleteVideoClip",
  "media:presignedSuccess",
  "resources:start",
  "resources:stop",
  "avatar:refresh"
}) do
  Zyra.registerNuiServer(eventName)
end

Zyra.registerNuiServer("screenshot:response", true, 45000.0)
Zyra.registerNuiServer("mugshot:response", true, 25000)

for _, eventName in ipairs({
  "user:loadData",
  "permissions:refresh",
  "players:joined",
  "players:left",
  "players:updated",
  "staff:tagFormatUpdate",
  "console:newLog",
  "avatar:received"
}) do
  Zyra.listenForServerNuiEvent(eventName)
end

RegisterNuiCallback("getTurnServerSettings", function(data, callback)
  Zyra.callbackAsync("getTurnServers", false, function(result)
    callback(result or GlobalState.zyra_admin_turn_server or {})
  end)
end)

RegisterNuiCallback("getTeleports", function(data, callback)
  callback(json.encode(Zyra.require("config.teleports"), { indent = true }))
end)

RegisterNUICallback("getServerInfo", function(data, callback)
  callback(true)
end)

RegisterNuiCallback("getHelp", function(data, callback)
  local chunk = load(LoadResourceFile(GetCurrentResourceName(), "config/help.lua"))
  callback(chunk())
end)

RegisterNuiCallback("getNearbyPlayers", function(data, callback)
  callback(Zyra.getNearbyPlayers(data, false, true, true))
end)

local function round2(value)
  return math.floor(value * 100) / 100
end

RegisterNuiCallback("getMyCoords", function(data, callback)
  local coords = GetEntityCoords(PlayerPedId())
  local heading = GetEntityHeading(PlayerPedId())

  callback({
    x = round2(coords.x),
    y = round2(coords.y),
    z = round2(coords.z),
    w = round2(heading)
  })
end)

RegisterNuiCallback("permissions:refresh", function(data, callback)
  local permissions = LoadJson("config.permissions")
  local mergedPermissions = {}

  for name, value in pairs(permissions.system) do
    mergedPermissions[name] = value
  end

  for name, value in pairs(permissions.addon_permissions) do
    mergedPermissions[name] = value
  end

  callback(mergedPermissions)
end)

Zyra.registerNetEvent("screenshot:request", function(data)
  FetchNui("screenshot:request", data)
end)

Zyra.registerNetEvent("external:stream:request", function(data)
  FetchNui("external:stream:request", data)
end)

Zyra.registerNetEvent("external:stream:stop", function(data)
  FetchNui("external:stream:stop", data)
end)

Zyra.registerNetEvent("spectate:remote:end", function(data)
  FetchNui("spectate:remote:end", data)
end)

Zyra.registerNetEvent("spectate:remote:request", function(data)
  FetchNui("spectate:remote:request", data)
end)

RegisterNuiCallback("inventory:getItemList", function(data, callback)
  callback(Zyra.inventory.getItems())
end)

RegisterNuiCallback("getAllVehicleModels", function(data, callback)
  callback(GetAllVehicleModels())
end)

local pendingMugshot = nil

Zyra.registerNetEvent("mugshot:request", function()
  if pendingMugshot then
    return
  end

  local mugshot = RegisterPedheadshot_3(PlayerPedId())
  if not mugshot or mugshot == 0 then
    return
  end

  pendingMugshot = mugshot

  CreateThread(function()
    local attempts = 0

    while not IsPedheadshotReady(mugshot) do
      Wait(0)
      attempts = attempts + 1

      if attempts > 600 then
        UnregisterPedheadshot(mugshot)

        if pendingMugshot == mugshot then
          pendingMugshot = nil
        end

        return
      end
    end

    FetchNui("mugshot:request", GetPedheadshotTxdString(mugshot))
  end)
end)

RegisterNuiCallback("mugshot:response", function(data, callback)
  callback(true)

  if not pendingMugshot then
    return
  end

  Zyra.triggerServerEvent("mugshot:response", data)
  UnregisterPedheadshot(pendingMugshot)
  pendingMugshot = nil
end)

Zyra.registerNetEvent("warning:received", function(data)
  SetNuiFocus(true, true)
  FetchNui("warning:received", data)
end)

RegisterNuiCallback("warning:clear", function(data, callback)
  SetNuiFocus(false, false)
  callback(true)
end)

local weatherTypes = {
  "CLEAR",
  "EXTRASUNNY",
  "CLOUDS",
  "OVERCAST",
  "RAIN",
  "CLEARING",
  "THUNDER",
  "SMOG",
  "FOGGY",
  "XMAS",
  "SNOW",
  "SNOWLIGHT",
  "BLIZZARD",
  "HALLOWEEN",
  "NEUTRAL",
  "RAIN_HALLOWEEN",
  "SNOW_HALLOWEEN"
}
local weatherHashes = {}
local weatherOptions = {}

for _, weather in ipairs(weatherTypes) do
  weatherHashes[joaat(weather)] = weather
  weatherOptions[#weatherOptions + 1] = {
    value = weather,
    label = weather:lower()
  }
end

RegisterNuiCallback("weather:getOptions", function(data, callback)
  callback(weatherOptions)
end)

Zyra.setInterval(function()
  local hour = GetClockHours()
  local minute = GetClockMinutes()
  local currentWeatherHash, nextWeatherHash, transition = GetWeatherTypeTransition()

  FetchNui("weather:update", {
    hour = hour,
    minute = minute,
    currentWeather = weatherHashes[currentWeatherHash],
    nextWeather = weatherHashes[nextWeatherHash],
    transitionCompletedPercentage = math.floor(transition * 100),
    rainLevel = math.floor(GetRainLevel() * 100)
  })
end, 1000)

Zyra.registerNetEvent("trigger_command", function(command)
  ExecuteCommand(command)
end)
