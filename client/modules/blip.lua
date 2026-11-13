local blips = {}

local function createBlip(data)
  local blip = AddBlipForCoord(data.coords.x, data.coords.y, data.coords.z)

  SetBlipSprite(blip, data.sprite)
  SetBlipColour(blip, data.color)
  SetBlipScale(blip, data.scale)
  SetBlipDisplay(blip, data.display)
  SetBlipAsShortRange(blip, data.shortRange)
  BeginTextCommandSetBlipName("STRING")
  AddTextComponentString(data.label)
  EndTextCommandSetBlipName(blip)

  blips[data.id] = {
    blip = blip,
    label = data.label,
    coords = data.coords,
    display = data.display,
    scale = data.scale,
    shortRange = data.shortRange,
    color = data.color,
    sprite = data.sprite,
    id = data.id
  }
end

Zyra.registerNetEvent("blips:create", function(data)
  if blips[data.id] then
    RemoveBlip(blips[data.id].blip)
  end

  createBlip(data)
end)

Zyra.registerNetEvent("blips:update", function(data)
  if not blips[data.id] then
    return
  end

  RemoveBlip(blips[data.id].blip)
  createBlip(data)
end)

Zyra.registerNetEvent("blips:delete", function(blipId)
  if not blips[blipId] then
    return
  end

  RemoveBlip(blips[blipId].blip)
  blips[blipId] = nil
end)

Zyra.registerNetEvent("blips:sync", function(data)
  for _, blip in ipairs(data) do
    createBlip(blip)
  end
end)