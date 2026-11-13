-- Fast Native & Math Localizations for Noclip (0ms High-FPS Loop Optimization)
local math_rad = math.rad
local math_cos = math.cos
local math_sin = math.sin
local math_sqrt = math.sqrt
local DisableControlAction = DisableControlAction
local IsDisabledControlPressed = IsDisabledControlPressed
local IsControlPressed = IsControlPressed
local GetEntityCoords = GetEntityCoords
local SetEntityCoordsNoOffset = SetEntityCoordsNoOffset
local GetFrameTime = GetFrameTime
local HudWeaponWheelIgnoreSelection = HudWeaponWheelIgnoreSelection

local noclipEnabled = false
local skipGroundSnapOnDisable = false
local noclipSpeed = 1.0
local noclipFallbackToggleLabel = "CTRL + X"

local disabledControls = {
  30,
  31,
  36,
  21,
  22,
  44,
  37,
  23,
  288,
  289,
  170,
  167,
  168,
  169,
  27
}

local function disableControls()
  HudWeaponWheelIgnoreSelection()

  for index = 1, #disabledControls do
    DisableControlAction(0, disabledControls[index], true)
  end
end

local function rotationToDirection(rotation)
  local pitch = math_rad(rotation.x)
  local yaw = math_rad(rotation.z)
  local cosPitch = math_cos(pitch)

  return {
    x = -math_sin(yaw) * cosPitch,
    y = math_cos(yaw) * cosPitch,
    z = math_sin(pitch)
  }
end

local function moveEntity(entity, cameraRotation)
  local multiplier

  if IsDisabledControlPressed(0, 21) then
    multiplier = 5.0
  elseif IsDisabledControlPressed(0, 36) then
    multiplier = 0.5
  else
    multiplier = 1.0
  end

  local forward = rotationToDirection(cameraRotation)
  local right = {
    x = -forward.y,
    y = forward.x,
    z = 0.0
  }
  local move = { x = 0.0, y = 0.0, z = 0.0 }

  if IsControlPressed(0, 32) then
    move.x = move.x + forward.x
    move.y = move.y + forward.y
    move.z = move.z + forward.z
  elseif IsControlPressed(0, 33) then
    move.x = move.x - forward.x
    move.y = move.y - forward.y
    move.z = move.z - forward.z
  end

  if IsControlPressed(0, 34) then
    move.x = move.x + right.x
    move.y = move.y + right.y
  elseif IsControlPressed(0, 35) then
    move.x = move.x - right.x
    move.y = move.y - right.y
  end

  if IsControlPressed(0, 51) then
    move.z = move.z - 1.0
  elseif IsControlPressed(0, 52) then
    move.z = move.z + 1.0
  end

  local length = math_sqrt(move.x * move.x + move.y * move.y + move.z * move.z)
  if length <= 0.0 then
    return
  end

  local coords = GetEntityCoords(entity)
  local step = noclipSpeed * multiplier * GetFrameTime() * 30.0

  SetEntityCoordsNoOffset(
    entity,
    coords.x + (move.x / length) * step,
    coords.y + (move.y / length) * step,
    coords.z + (move.z / length) * step,
    true,
    true,
    true
  )
end

local function getNoclipEntity()
  return Zyra.cache.vehicle or Zyra.cache.ped
end

local function prepareNoclipEntity()
  local entity = getNoclipEntity()

  if Zyra.cache.vehicle then
    SetUserRadioControlEnabled(false)
    SetHornEnabled(Zyra.cache.vehicle, false)
  end

  SetEntityInvincible(entity, true)
  SetEntityCollision(entity, false, false)
  SetEntityAlpha(entity, 127, false)
  SetEveryoneIgnorePlayer(PlayerId(), true)
  SetPoliceIgnorePlayer(PlayerId(), true)
  SetPedCanRagdoll(entity, false)
  ClearPedTasksImmediately(entity)
  ForcePedMotionState(PlayerPedId(), -294553821, true, 0, true)
  FreezeEntityPosition(entity, true)
  Wait(100)
end

local function restoreNoclipEntity()
  local ped = Zyra.cache.ped

  if not LocalPlayer.state["zyra_admin:player:godmode"] then
    SetEntityInvincible(ped, false)
  end

  if not LocalPlayer.state["zyra_admin:player:invisible"] then
    SetEntityVisible(ped, true, false)
    SetEntityAlpha(ped, 255, false)
  end

  if Zyra.cache.vehicle then
    SetEntityVisible(Zyra.cache.vehicle, true, false)
    SetEntityInvincible(Zyra.cache.vehicle, false)
    ResetEntityAlpha(Zyra.cache.vehicle)
    NetworkSetEntityInvisibleToNetwork(ped, true)
    SetEntityCollision(Zyra.cache.vehicle, true, true)
    SetVehicleCanBreak(Zyra.cache.vehicle, true)
    SetVehicleWheelsCanBreak(Zyra.cache.vehicle, true)
    SetUserRadioControlEnabled(true)
    SetHornEnabled(Zyra.cache.vehicle, true)
    FreezeEntityPosition(Zyra.cache.vehicle, false)
  else
    ClearPedTasksImmediately(ped)
  end

  SetEntityCollision(ped, true, true)
  SetEveryoneIgnorePlayer(PlayerId(), false)
  SetPoliceIgnorePlayer(PlayerId(), false)
  SetPedCanRagdoll(ped, true)
  FreezeEntityPosition(ped, false)

  noclipSpeed = 1.0

  if skipGroundSnapOnDisable then
    return
  end

  local coords = GetEntityCoords(ped)
  local found, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z, false)
  if found then
    SetEntityCoordsNoOffset(Zyra.cache.vehicle or ped, coords.x, coords.y, groundZ + 1.0, true, true, true)
  end
end

local function applyNoclipVisibility()
  local entity = getNoclipEntity()

  SetEntityAlpha(entity, 127.5, false)
  SetEntityVisible(entity, false, false)
  SetLocalPlayerVisibleLocally(true)
  SetEveryoneIgnorePlayer(Zyra.cache.playerId, true)
  SetPoliceIgnorePlayer(Zyra.cache.playerId, true)
end

local function startNoclipLoop()
  skipGroundSnapOnDisable = false
  prepareNoclipEntity()

  CreateThread(function()
    while noclipEnabled do
      local entity = getNoclipEntity()

      disableControls()
      applyNoclipVisibility()

      local cameraRotation = GetGameplayCamRot(2)
      SetEntityHeading(entity, math.max(0, cameraRotation.z % 360))
      moveEntity(entity, cameraRotation)

      if IsControlJustPressed(0, 15) then
        noclipSpeed = noclipSpeed + 0.25
      elseif IsControlJustPressed(0, 14) then
        noclipSpeed = math.max(0.1, noclipSpeed - 0.25)
      elseif IsControlJustPressed(0, 27) or IsControlJustPressed(0, 348) then
        noclipSpeed = 1.0
      elseif IsDisabledControlJustPressed(0, 37) or IsControlJustPressed(0, 192) then
        FetchNui("toggleNoclipControls")
      elseif IsDisabledControlPressed(0, 36) and IsControlJustPressed(0, 73) then
        ToggleNoclip(false, true)
      end

      Wait(0)
    end

    restoreNoclipEntity()
  end)
end

function ToggleNoclip(enabled, skipGroundSnap, updateMenuToggle)
  if type(enabled) ~= "boolean" then
    enabled = not noclipEnabled
  end

  if type(updateMenuToggle) ~= "boolean" then
    updateMenuToggle = true
  end

  if enabled then
    if not noclipEnabled then
      noclipEnabled = true
      LocalPlayer.state:set("zyra_admin_player_noclip", true, true)
      FetchNui("toggleNoclipControls", {
        value = true,
        toggleKey = noclipFallbackToggleLabel
      })
      startNoclipLoop()
    end
  elseif noclipEnabled then
    skipGroundSnapOnDisable = skipGroundSnap or false
    noclipEnabled = false
    LocalPlayer.state:set("zyra_admin_player_noclip", false, true)
    FetchNui("toggleNoclipControls", { value = false })

    if updateMenuToggle then
      FetchNui("triggerToggle", { action = "noclip" })
    end
  end
end

function GetNoclipState()
  return noclipEnabled
end

onResourceStop(function()
  if noclipEnabled then
    restoreNoclipEntity()
  end
end)
