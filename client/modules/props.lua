local PlayerPedId = PlayerPedId
local GetEntityCoords = GetEntityCoords
local SetEntityCoords = SetEntityCoords
local SetEntityRotation = SetEntityRotation
local GetEntityRotation = GetEntityRotation
local DeleteEntity = DeleteEntity
local DoesEntityExist = DoesEntityExist
local Wait = Wait
local CreateThread = CreateThread
local vector3 = vector3

local spawnedProps = {}
local placingProp = false
local placement = {
  model = "",
  type = "",
  entity = 0,
  metadata = {}
}
local lastRaycastCoords = vector3(0.0, 0.0, 0.0)
local placementRotation = {
  x = 0.0,
  y = 0.0,
  z = 0.0
}
local rotationAxis = 3
local raycastDistance = 5.0
local renderDistance = Config.props_render_distance or 500.0
local placementKeybinds = {}

placementKeybinds.Place = Zyra.addKeybind({
  name = "zyra_admin:prop:place",
  description = "Place a prop",
  disabled = true,
  defaultKey = "RETURN",
  onPressed = function()
    FinishPropPlacement()
  end
})

placementKeybinds.Remove = Zyra.addKeybind({
  name = "zyra_admin:prop:remove",
  description = "Remove a prop",
  disabled = true,
  defaultKey = "BACK",
  onPressed = function()
    CancelPropPlacement()
  end
})

placementKeybinds.RotateProp = Zyra.addKeybind({
  name = "zyra_admin:prop:rotate",
  description = "Rotate the prop around the X axis",
  disabled = true,
  defaultMapper = "MOUSE_WHEEL",
  defaultKey = "IOM_WHEEL_UP",
  secondaryKey = "IOM_WHEEL_DOWN",
  onPressed = function()
    local up = IsControlJustPressed(0, 15)
    local down = IsControlJustPressed(0, 14)
    local amount = 5.0

    if rotationAxis == 1 then
      placementRotation.x = placementRotation.x + (up and amount or down and -amount or 0)
    elseif rotationAxis == 2 then
      placementRotation.y = placementRotation.y + (up and amount or down and -amount or 0)
    elseif rotationAxis == 3 then
      placementRotation.z = placementRotation.z + (up and amount or down and -amount or 0)
    end

    SetEntityRotation(placement.entity, placementRotation.x, placementRotation.y, placementRotation.z, 2, false)
  end
})

placementKeybinds.ToggleRotationAxis = Zyra.addKeybind({
  name = "zyra_admin:prop:toggle_rotation_axis",
  description = "Toggle the rotation axis",
  disabled = true,
  defaultKey = "LMENU",
  onPressed = function()
    rotationAxis = rotationAxis + 1
    if rotationAxis > 3 then
      rotationAxis = 1
    end

    FetchNui("updateRotationAxis", rotationAxis)
  end
})

placementKeybinds.IncreaseRaycastDistance = Zyra.addKeybind({
  name = "zyra_admin:prop:increase_raycast_distance",
  description = "Increase the raycast distance",
  disabled = true,
  defaultKey = "UP",
  onPressed = function()
    raycastDistance = math.min(50.0, raycastDistance + 0.5)
  end
})

placementKeybinds.DecreaseRaycastDistance = Zyra.addKeybind({
  name = "zyra_admin:prop:decrease_raycast_distance",
  description = "Decrease the raycast distance",
  disabled = true,
  defaultKey = "DOWN",
  onPressed = function()
    raycastDistance = math.max(0.1, raycastDistance - 0.5)
  end
})

local function enablePlacementKeybinds()
  for _, keybind in pairs(placementKeybinds) do
    keybind:disable(false)
  end
end

local function disablePlacementKeybinds()
  for _, keybind in pairs(placementKeybinds) do
    keybind:disable(true)
  end
end

local function deleteEntity(entity)
  if DoesEntityExist(entity) then
    if IsEntityAPed(entity) then
      DeletePed(entity)
    elseif IsEntityAVehicle(entity) then
      DeleteVehicle(entity)
    else
      DeleteEntity(entity)
    end
  end
end

local function togglePlacementControls(enabled)
  FetchNui("toggleEntityPlacerControls", enabled)
end

local function round(value, decimals)
  local multiplier = 10 ^ decimals
  return math.floor(value * multiplier) / multiplier
end

local function isValidModel(model, entityType)
  if not IsModelValid(model) and not IsModelInCdimage(model) then
    return false
  end

  if entityType == "ped" then
    return IsModelAPed(model)
  end

  if entityType == "vehicle" then
    return IsModelAVehicle(model)
  end

  if entityType == "object" then
    return not IsModelAVehicle(model) and not IsModelAPed(model)
  end

  return false
end

local function requestModel(model)
  local modelHash = type(model) == "number" and model or joaat(model)

  while not HasModelLoaded(modelHash) do
    RequestModel(modelHash)
    Wait(0)
  end

  return modelHash
end

local function requestAnimDict(dict)
  if HasAnimDictLoaded(dict) then
    return true
  end

  RequestAnimDict(dict)

  local attempts = 500
  while not HasAnimDictLoaded(dict) and attempts > 0 do
    Wait(0)
    attempts = attempts - 1
  end

  return HasAnimDictLoaded(dict)
end

local function playPedAnimation(ped, metadata)
  if not metadata or not metadata.animation then
    return
  end

  local animation = metadata.animation
  if not animation.dict or animation.dict == "" or not animation.name or animation.name == "" then
    return
  end

  if not requestAnimDict(animation.dict) then
    return
  end

  TaskPlayAnim(ped, animation.dict, animation.name, 8.0, -8.0, -1, animation.flag or 1, 0.0, false, false, false)
end

local function capturePlacementData()
  local coords = GetEntityCoords(placement.entity)

  return {
    name = placement.name,
    model = placement.model,
    type = placement.type,
    metadata = placement.metadata or {},
    coords = {
      x = round(coords.x, 2),
      y = round(coords.y, 2),
      z = round(coords.z, 2)
    },
    rotation = {
      x = round(placementRotation.x, 2),
      y = round(placementRotation.y, 2),
      z = round(placementRotation.z, 2)
    }
  }
end

function FinishPropPlacement()
  Zyra.triggerServerEvent("props:create", capturePlacementData())
  placingProp = false
  togglePlacementControls(false)
  deleteEntity(placement.entity)
  disablePlacementKeybinds()
end

function CancelPropPlacement()
  placingProp = false
  togglePlacementControls(false)
  deleteEntity(placement.entity)
  disablePlacementKeybinds()
end

local function createPlacedEntity(data)
  if not isValidModel(data.model, data.type) then
    return
  end

  local model = requestModel(data.model)
  local entity = 0

  if data.type == "object" then
    entity = CreateObjectNoOffset(model, data.coords.x, data.coords.y, data.coords.z, false, true, false)
  elseif data.type == "ped" then
    entity = CreatePed(1, model, data.coords.x, data.coords.y, data.coords.z, 0.0, false, true)
    TaskSetBlockingOfNonTemporaryEvents(entity, true)
  elseif data.type == "vehicle" then
    entity = CreateVehicle(model, data.coords.x, data.coords.y, data.coords.z, 0.0, false, true)

    if data.metadata and data.metadata.doors_unlocked then
      SetVehicleDoorsLocked(entity, -1)
    else
      SetVehicleDoorsLocked(entity, 10)
    end

    if data.plate then
      SetVehicleNumberPlateText(entity, data.plate)
    end
  end

  SetModelAsNoLongerNeeded(model)

  CreateThread(function()
    while not DoesEntityExist(entity) do
      Wait(0)
    end

    FreezeEntityPosition(entity, true)
    SetEntityCoordsNoOffset(entity, data.coords.x, data.coords.y, data.coords.z, false, false, false)
    SetEntityHeading(entity, data.rotation.z)
    SetEntityInvincible(entity, true)
    SetEntityRotation(entity, data.rotation.x, data.rotation.y, data.rotation.z, 2, false)

    if data.type == "ped" and data.metadata then
      playPedAnimation(entity, data.metadata)
    end

    spawnedProps[data.id] = {
      id = data.id,
      model = data.model,
      entity = entity,
      type = data.type,
      coords = data.coords,
      rotation = data.rotation,
      plate = data.plate,
      name = data.name,
      metadata = data.metadata
    }

    FetchNui("props:created", spawnedProps[data.id])
  end)
end

local function updatePlacementFromRaycast()
  if not DoesEntityExist(placement.entity) then
    return
  end

  local hit, coords = Zyra.raycast.fromCamera(nil, nil, raycastDistance)
  if not hit then
    return
  end

  if coords == lastRaycastCoords then
    return
  end

  lastRaycastCoords = coords
  SetEntityCoords(placement.entity, coords.x, coords.y, coords.z, true, false, false, true)
  SetEntityRotation(placement.entity, placementRotation.x, placementRotation.y, placementRotation.z, 2, false)
end

RegisterNuiCallback("props:create", function(data, callback)
  if placingProp then
    callback(false)
    return
  end

  if not isValidModel(data.model, data.type) then
    Zyra.notify(Locales.error, Locales.invalid_model, 4000, "error")
    callback(false)
    return
  end

  callback(true)
  Visibility.hidePanel()
  SetFollowPedCamViewMode(4)

  local ped = GetPlayerPed(source)
  local coords = GetEntityCoords(ped)
  local forward = GetEntityForwardVector(ped)
  local spawnCoords = coords + forward * 2.0
  local model = requestModel(data.model)
  local entity = 0

  if data.type == "object" or data.type == "vehicle" then
    entity = CreateObject(model, round(spawnCoords.x, 2), round(spawnCoords.y, 2), round(spawnCoords.z, 2), false, true, false)
  elseif data.type == "ped" then
    entity = CreatePed(1, model, round(spawnCoords.x, 2), round(spawnCoords.y, 2), round(spawnCoords.z, 2), 0.0, false, true)
    TaskSetBlockingOfNonTemporaryEvents(entity, true)
  end

  SetModelAsNoLongerNeeded(model)
  FreezeEntityPosition(entity, true)
  SetEntityCollision(entity, false, false)
  SetEntityRotation(entity, 0.0, 0.0, 0.0, 2, false)
  SetEntityAlpha(entity, 200, false)

  placement.entity = entity
  placement.name = data.name
  placement.model = data.model
  placement.type = data.type
  placement.metadata = data.metadata or {}
  placement.rotation = { x = 0.0, y = 0.0, z = 0.0 }
  placementRotation = { x = 0.0, y = 0.0, z = 0.0 }
  placingProp = true

  CreateThread(function()
    enablePlacementKeybinds()
    togglePlacementControls(true)

    while placingProp do
      Wait(0)
      updatePlacementFromRaycast()
    end

    disablePlacementKeybinds()
  end)
end)

RegisterNuiCallback("props:add", function(data, callback)
  if not isValidModel(data.model, data.type) then
    Zyra.notify(Locales.error, Locales.invalid_model, 4000, "error")
    callback(false)
    return
  end

  Zyra.triggerServerEvent("props:create", data)
  callback(true)
end)

Zyra.registerNuiServerCallback("props:get")
Zyra.registerNuiServerCallback("props:update")
Zyra.registerNuiServerCallback("props:delete")

Zyra.registerNetEvent("props:deleted", function(propId)
  if not spawnedProps[propId] then
    return
  end

  deleteEntity(spawnedProps[propId].entity)
  spawnedProps[propId] = nil
  FetchNui("props:deleted", propId)
end)

Zyra.registerNetEvent("props:created", function(data)
  createPlacedEntity(data)
end)

Zyra.registerNetEvent("props:updated", function(data)
  if spawnedProps[data.id] then
    deleteEntity(spawnedProps[data.id].entity)
    spawnedProps[data.id] = nil
  end

  createPlacedEntity(data)
end)

AddEventHandler("onClientResourceStart", function(resourceName)
  if resourceName ~= GetCurrentResourceName() then
    return
  end

  while not NetworkIsPlayerActive(PlayerId()) do
    Wait(300)
  end

  Wait(1000)

  local props = Zyra.callbackSync("props:get", false)
  if props then
    for _, prop in pairs(props) do
      spawnedProps[prop.id] = {
        id = prop.id,
        model = prop.model,
        entity = 0,
        type = prop.type,
        coords = prop.coords,
        rotation = prop.rotation,
        plate = prop.plate,
        name = prop.name,
        metadata = prop.metadata
      }
    end
  end
end)

CreateThread(function()
  while true do
    local playerCoords = GetEntityCoords(PlayerPedId())

    for _, prop in pairs(spawnedProps) do
      local propCoords = vector3(prop.coords.x, prop.coords.y, prop.coords.z)
      if #(playerCoords - propCoords) < renderDistance then
        if prop.entity == 0 or not DoesEntityExist(prop.entity) then
          createPlacedEntity(prop)
        end
      end
    end

    Wait(1000)
  end
end)

onResourceStop(function()
  deleteEntity(placement.entity)

  for _, prop in pairs(spawnedProps) do
    if DoesEntityExist(prop.entity) then
      deleteEntity(prop.entity)
    end
  end
end)