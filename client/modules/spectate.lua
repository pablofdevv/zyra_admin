local GetPlayerServerId = GetPlayerServerId
local PlayerId = PlayerId
local PlayerPedId = PlayerPedId
local NetworkIsInSpectatorMode = NetworkIsInSpectatorMode
local NetworkSetInSpectatorMode = NetworkSetInSpectatorMode
local GetEntityCoords = GetEntityCoords
local SetEntityCoords = SetEntityCoords
local Wait = Wait
local CreateThread = CreateThread

local currentServerId = GetPlayerServerId(PlayerId())

local Spectate = {
  target = {
    ped = nil,
    id = nil
  },
  lastCoords = nil,
  isRunning = false
}

Zyra.addKeybind({
  name = "zyra_admin:spectate_close",
  description = "Close the spectate menu",
  defaultKey = "Escape",
  onPressed = function()
    if Spectate.target.ped then
      Spectate:stop()
    elseif LocalPlayer.state.zyra_admin_is_controlling then
      Zyra.callbackSync("actions:control", false, { stop = true })
      FetchNui("toggleSpectateControls", false)
    end
  end
})

Zyra.addKeybind({
  name = "zyra_admin:spectate_prev",
  description = "Spectate previous player",
  defaultKey = "LEFT",
  onPressed = function()
    if Spectate.target.ped then
      FetchNui("spectate:navigate", "prev")
    end
  end
})

Zyra.addKeybind({
  name = "zyra_admin:spectate_next",
  description = "Spectate next player",
  defaultKey = "RIGHT",
  onPressed = function()
    if Spectate.target.ped then
      FetchNui("spectate:navigate", "next")
    end
  end
})

function Spectate:start(serverId, coords)
  if self.isRunning then
    self:switchTarget(serverId, coords)
    return
  end

  local ped = PlayerPedId()
  if self.lastCoords == nil then
    self.lastCoords = GetEntityCoords(ped)
  end

  self.fadeOut()

  local spectatorCoords = self.calculateSpectatorCoords(coords)
  SetEntityCoords(ped, spectatorCoords.x, spectatorCoords.y, spectatorCoords.z, false, false, false, false)
  Wait(500)

  local targetPed = self.resolvePed(serverId)
  if not targetPed then
    SetEntityCoords(ped, self.lastCoords.x, self.lastCoords.y, self.lastCoords.z, false, false, false, false)
    self.lastCoords = nil
    self.fadeIn()
    return
  end

  self.target.ped = targetPed
  self.target.id = serverId
  self.isRunning = true
  self:teleport()

  CreateThread(function()
    SetEntityVisible(Zyra.cache.ped, false, false)

    if not GetPlayerInvincible(Zyra.cache.playerId) then
      SetPlayerInvincible(Zyra.cache.playerId, true)
    end

    while Spectate.isRunning do
      Wait(300)

      if Spectate.isRunning then
        SetEntityVisible(Zyra.cache.ped, false, false)
      end
    end
  end)

  NetworkSetInSpectatorMode(true, targetPed)
  SetMinimapInSpectatorMode(true, targetPed)
  LocalPlayer.state:set("zyra_admin_is_spectating", true, true)
  FetchNui("toggleSpectateControls", true)
  FetchNui("spectate:setTarget", serverId)
  self.fadeIn()
end

function Spectate:switchTarget(serverId, coords)
  self.fadeOut()
  self.isRunning = false
  self:start(serverId, coords)
end

function Spectate:stop()
  self.fadeOut()
  Zyra.callbackAsync("actions:spectate_stop", {})

  self.isRunning = false
  NetworkSetInSpectatorMode(false, nil)
  SetMinimapInSpectatorMode(false, nil)

  self.target = {
    ped = nil,
    id = nil
  }

  if self.lastCoords then
    SetEntityCoords(PlayerPedId(), self.lastCoords.x, self.lastCoords.y, self.lastCoords.z, false, false, false, false)
  end

  self.lastCoords = nil
  SetEntityVisible(PlayerPedId(), true, false)
  ResetEntityAlpha(PlayerPedId())

  if GetPlayerInvincible(Zyra.cache.playerId) and not IsGodMode() then
    SetPlayerInvincible(Zyra.cache.playerId, false)
  end

  self.fadeIn()
  FetchNui("toggleSpectateControls", false)
  LocalPlayer.state:set("zyra_admin_is_spectating", false, true)
  Visibility.hideMenu()
  OpenPanel()
end

function Spectate:teleport()
  if self.target.ped == nil then
    return
  end

  CreateThread(function()
    while self.isRunning do
      if self.target.ped then
        if not DoesEntityExist(self.target.ped) then
          local targetPed = GetPlayerPed(self.target.id)

          if targetPed > 0 then
            if targetPed ~= self.target.ped then
              self.target.ped = targetPed
            end
          else
            self:stop()
            break
          end
        end
      end

      if self.target.ped then
        local spectatorCoords = self.calculateSpectatorCoords(GetEntityCoords(self.target.ped))
        SetEntityCoords(PlayerPedId(), spectatorCoords.x, spectatorCoords.y, spectatorCoords.z, false, false, false, false)
      end

      Wait(500)
    end
  end)
end

function Spectate.resolvePed(serverId)
  local attempts = 0
  local player = GetPlayerFromServerId(serverId)
  local ped = player and GetPlayerPed(player) or 0

  if ped ~= 0 then
    return ped
  end

  while ped == 0 and attempts < 3000 do
    Wait(100)

    player = GetPlayerFromServerId(serverId)
    if player then
      ped = GetPlayerPed(player) or 0
    else
      ped = 0
    end

    if ped ~= 0 then
      return ped
    end

    attempts = attempts + 1
  end

  return false
end

function Spectate.calculateSpectatorCoords(coords)
  return vec3(coords.x, coords.y, coords.z - 15.0)
end

function Spectate.fadeOut()
  DoScreenFadeOut(500)

  while not IsScreenFadedOut() do
    Wait(5)
  end
end

function Spectate.fadeIn()
  DoScreenFadeIn(500)

  while IsScreenFadingIn() do
    Wait(5)
  end
end

function StartSpectating(serverId, coords)
  if not serverId or not coords then
    return
  end

  Spectate:start(serverId, coords)
end

Zyra.registerNetEvent("spectate:stop", function()
  Spectate:stop()
end)

RegisterNUICallback("spectateStop", function(data, callback)
  Spectate:stop()
  callback(true)
end)

RegisterNUICallback("spectate:navigate", function(data, callback)
  callback(true)
end)

onResourceStop(function()
  if LocalPlayer.state.zyra_admin_is_spectating then
    Spectate:stop()
  end
end)