function FlipVehicle(networkId)
  local vehicle = NetworkGetEntityFromNetworkId(networkId)
  local coords = GetEntityCoords(vehicle)

  SetEntityCoords(vehicle, coords.x, coords.y, coords.z + 0.5, true, false, true, false)
  SetEntityRotation(vehicle, 0.0, 0.0, GetEntityHeading(vehicle), 2, true)
  SetVehicleOnGroundProperly(vehicle)
  SetVehicleEngineOn(vehicle, true, true, false)
end