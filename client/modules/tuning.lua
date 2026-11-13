local modTypes = {
  ENGINE = 11,
  BRAKES = 12,
  SUSPENSION = 15,
  ARMOR = 16,
  TRANSMISSION = 13,
  TURBO = 18
}

local speedMultiplier = Config.SpeedUnit == "kmh" and 3.6 or 2.236936
local vehicleModelNames = {}

local function getModInfo(vehicle, modType)
  return {
    current = GetVehicleMod(vehicle, modType) + 1,
    max = GetNumVehicleMods(vehicle, modType)
  }
end

function GetVehicleInfo(vehicle)
  SetVehicleModKit(vehicle, 0)

  local vehicleName = GetVehicleNameFromHash(GetEntityModel(vehicle))

  return {
    model = vehicleName.name,
    label = vehicleName.label,
    topSpeed = math.floor(GetVehicleEstimatedMaxSpeed(vehicle) * speedMultiplier),
    engine = getModInfo(vehicle, modTypes.ENGINE),
    brakes = getModInfo(vehicle, modTypes.BRAKES),
    suspension = getModInfo(vehicle, modTypes.SUSPENSION),
    armor = getModInfo(vehicle, modTypes.ARMOR),
    transmission = getModInfo(vehicle, modTypes.TRANSMISSION),
    turbo = IsToggleModOn(vehicle, modTypes.TURBO),
    liveries = {
      current = GetVehicleLivery(vehicle),
      max = GetVehicleLiveryCount(vehicle)
    },
    roof_liveries = {
      current = GetVehicleRoofLivery(vehicle),
      max = GetVehicleRoofLiveryCount(vehicle)
    }
  }
end

function ProcessVehicleList(vehicles)
  local processed = {}

  for _, vehicle in ipairs(vehicles) do
    if not vehicleModelNames[vehicle.modelHash] then
      vehicleModelNames[vehicle.modelHash] = GetDisplayNameFromVehicleModel(vehicle.modelHash):lower()
    end

    processed[#processed + 1] = {
      plate = vehicle.plate,
      mods = vehicle.mods,
      modelHash = vehicle.modelHash,
      model = vehicleModelNames[vehicle.modelHash]
    }
  end

  return processed
end

RegisterNuiCallback("tuning:getVehicleInfo", function(data, callback)
  local vehicle = Zyra.cache.vehicle
  if not vehicle then
    callback(false)
    return
  end

  callback(GetVehicleInfo(vehicle))
end)

RegisterNuiCallback("tuning:setMod", function(data, callback)
  local vehicle = Zyra.cache.vehicle
  if not vehicle or not HasPermission("vehicles.set_mods", true, true) then
    callback(false)
    return
  end

  SetVehicleMod(vehicle, data.modType, data.modIndex, false)
  callback(true)
end)

RegisterNuiCallback("tuning:toggleMod", function(data, callback)
  local vehicle = Zyra.cache.vehicle
  if not vehicle or not HasPermission("vehicles.set_mods", true, true) then
    callback(false)
    return
  end

  ToggleVehicleMod(vehicle, modTypes.TURBO, data.toggle)
  callback(true)
end)

RegisterNuiCallback("tuning:setLivery", function(data, callback)
  local vehicle = Zyra.cache.vehicle
  if not vehicle then
    callback(false)
    return
  end

  SetVehicleLivery(vehicle, data.liveryIndex)
  callback(true)
end)

RegisterNuiCallback("tuning:setRoofLivery", function(data, callback)
  local vehicle = Zyra.cache.vehicle
  if not vehicle then
    callback(false)
    return
  end

  SetVehicleRoofLivery(vehicle, data.roofLiveryIndex)
  callback(true)
end)