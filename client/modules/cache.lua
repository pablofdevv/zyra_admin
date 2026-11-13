Zyra.registerNetEvent("cache:vehicleModels", function(chunkIndex)
  if type(chunkIndex) ~= "number" then
    return
  end

  local ok, vehicleModels = pcall(GetAllVehicleModels)
  if not ok then
    print("[Cache] Failed to get vehicle models:", vehicleModels)
    return
  end

  if type(vehicleModels) ~= "table" then
    print("[Cache] Invalid vehicle models data")
    return
  end

  Zyra.triggerServerEventLatent("cache:vehicleModels", 30000.0, chunkIndex, vehicleModels)
end)