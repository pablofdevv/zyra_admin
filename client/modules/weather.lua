local NetworkOverrideClockTime = NetworkOverrideClockTime
local SetWeatherTypeNowPersist = SetWeatherTypeNowPersist
local SetWeatherTypeNow = SetWeatherTypeNow
local SetWeatherTypePersist = SetWeatherTypePersist
local SetForceVehicleTrails = SetForceVehicleTrails
local SetForcePedFootstepsTracks = SetForcePedFootstepsTracks
local Wait = Wait
local CreateThread = CreateThread
local type = type

if not Config.weather or not Config.weather.enabled then
  return
end

local frozenTimeScale = 99999999
local defaultTimeScale = 2000
local defaultTime = { hour = 12, minute = 0 }
local defaultWeather = {
  weather = "EXTRASUNNY",
  windSpeed = 0.2,
  windDirection = 0,
  hasSnow = false
}
local snowWeatherTypes = {
  XMAS = true,
  SNOW = true,
  SNOWLIGHT = true,
  BLIZZARD = true,
  SNOW_HALLOWEEN = true
}

local playerState = LocalPlayer.state
local freezeTime = GlobalState.freezeTime == true
local timeScale = type(GlobalState.timeScale) == "number" and GlobalState.timeScale or defaultTimeScale
local currentTime = type(GlobalState.currentTime) == "table" and GlobalState.currentTime or defaultTime
local currentWeather = type(GlobalState.weather) == "table" and GlobalState.weather or defaultWeather
local snowEnabled = false
local playerWeatherLoopRunning = false

local function isLocalPlayerBag(bagName)
  local serverId = cache.serverId or GetPlayerServerId(PlayerId())
  return bagName == ("player:%s"):format(serverId)
end

local function isTable(value)
  return type(value) == "table"
end

local function applyClock()
  if not playerState.syncWeather then
    return
  end

  NetworkOverrideClockTime(currentTime.hour, currentTime.minute, 0)
  _ENV.NetworkOverrideClockMillisecondsPerGameMinute(freezeTime and frozenTimeScale or timeScale)
end

AddStateBagChangeHandler("currentTime", "global", function(bagName, key, value)
  if not isTable(value) then
    return
  end

  currentTime = value
  applyClock()
end)

AddStateBagChangeHandler("timeScale", "global", function(bagName, key, value)
  if type(value) ~= "number" then
    return
  end

  timeScale = value
  applyClock()
end)

AddStateBagChangeHandler("freezeTime", "global", function(bagName, key, value)
  if type(value) ~= "boolean" then
    return
  end

  freezeTime = value
  applyClock()
end)

local function isSnowWeather(weatherName)
  return snowWeatherTypes[weatherName] == true
end

local function disableSnow()
  if not snowEnabled then
    return
  end

  SetForceVehicleTrails(false)
  SetForcePedFootstepsTracks(false)
  ReleaseNamedScriptAudioBank("ICE_FOOTSTEPS")
  ReleaseNamedScriptAudioBank("SNOW_FOOTSTEPS")
  ForceSnowPass(false)
  WaterOverrideSetStrength(0.5)
  RemoveNamedPtfxAsset("core_snow")

  if IsIplActive("alamo_ice") then
    RemoveIpl("alamo_ice")
  end

  snowEnabled = false
end

local function enableSnow()
  if snowEnabled then
    return
  end

  lib.requestNamedPtfxAsset("core_snow", 1000)
  UseParticleFxAsset("core_snow")
  ForceSnowPass(true)
  SetForceVehicleTrails(true)
  SetForcePedFootstepsTracks(true)
  RequestScriptAudioBank("ICE_FOOTSTEPS", false)
  RequestScriptAudioBank("SNOW_FOOTSTEPS", false)
  WaterOverrideSetStrength(0.9)

  if GetResourceState("nve_iced_alamo") ~= "missing" then
    RequestIpl("alamo_ice")
  end

  snowEnabled = true
end

local function applySyncedWeather(immediate)
  if not playerState.syncWeather then
    return
  end

  SetRainLevel(-1.0)

  if immediate then
    SetWeatherTypeNowPersist(currentWeather.weather)
  else
    SetWeatherTypeOvertimePersist(currentWeather.weather, 60.0)
  end

  if type(currentWeather.windDirection) == "number" then
    SetWindDirection(math.rad(currentWeather.windDirection))
  end

  if type(currentWeather.windSpeed) == "number" then
    SetWind(currentWeather.windSpeed / 2)
  end

  if currentWeather.hasSnow or isSnowWeather(currentWeather.weather) then
    enableSnow()
  elseif snowEnabled then
    disableSnow()
  end
end

local function applyPlayerWeather()
  local weather = playerState.playerWeather or "EXTRASUNNY"

  SetRainLevel(0.0)
  SetWeatherTypePersist(weather)
  SetWeatherTypeNow(weather)
  SetWeatherTypeNowPersist(weather)

  if isSnowWeather(weather) then
    enableSnow()
  else
    disableSnow()
  end
end

local function startPlayerWeatherLoop()
  if playerWeatherLoopRunning then
    return
  end

  playerWeatherLoopRunning = true

  SetTimeout(0, function()
    while not playerState.syncWeather do
      applyPlayerWeather()
      Wait(2500)
    end

    playerWeatherLoopRunning = false
  end)
end

AddStateBagChangeHandler("weather", "global", function(bagName, key, value)
  if not isTable(value) then
    return
  end

  currentWeather = value
  applySyncedWeather(false)
end)

local function applyBlackout(enabled)
  if type(enabled) == "boolean" then
    SetArtificialLightsState(enabled)
  end

  SetArtificialLightsStateAffectsVehicles(false)
end

AddStateBagChangeHandler("blackOut", "global", function(bagName, key, value)
  applyBlackout(value)
end)

AddStateBagChangeHandler("playerBlackOut", nil, function(bagName, key, value)
  if isLocalPlayerBag(bagName) then
    applyBlackout(value)
  end
end)

AddStateBagChangeHandler("syncWeather", nil, function(bagName, key, value)
  if not isLocalPlayerBag(bagName) then
    return
  end

  if value then
    applyClock()
    applySyncedWeather(true)
  else
    _ENV.NetworkOverrideClockMillisecondsPerGameMinute(frozenTimeScale)
    NetworkOverrideClockTime(21, 0, 0)
    startPlayerWeatherLoop()
  end
end)

CreateThread(function()
  while not NetworkIsSessionStarted() do
    Wait(100)
  end

  SetWind(0.1)
  WaterOverrideSetStrength(0.5)

  if playerState.syncWeather == nil then
    playerState:set("syncWeather", true, true)
  end

  if playerState.playerBlackOut == nil then
    playerState:set("playerBlackOut", false, true)
  end

  if playerState.playerWeather == nil then
    playerState:set("playerWeather", "EXTRASUNNY", true)
  end

  applyClock()
  applySyncedWeather(true)
  applyBlackout(GlobalState.blackOut)
end)