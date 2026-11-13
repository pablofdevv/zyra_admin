local zones = {}

exports("getZoneUtils", function()
  return {
    canRemoveVehicleFromZone = function(coords)
      for _, zone in pairs(zones) do
        if zone:contains(vector3(coords.x, coords.y, coords.z)) then
          return not zone.metadata.vehicle_whitelist
        end
      end

      return true
    end
  }
end)

local function createZone(data)
  local points = {}

  for _, point in ipairs(data.points) do
    points[#points + 1] = vector3(point[2], point[1], 0)
  end

  zones[data.id] = lib.zones.poly({
    id = data.id,
    points = points,
    thickness = data.height,
    debug = false,
    name = data.name,
    height = data.height,
    rgba = data.rgba,
    customHandler = data.customHandler,
    metadata = data.metadata
  })
end

Zyra.addEventHandler("zones:created", function(data)
  createZone(data)
end)

Zyra.addEventHandler("zones:deleted", function(zoneId)
  local zone = zones[zoneId]
  if zone then
    zone:remove()
    zones[zoneId] = nil
  end
end)

Zyra.addEventHandler("zones:updated", function(data)
  local zone = zones[data.id]
  if zone then
    zone:remove()
    zones[data.id] = nil
  end

  createZone(data)
end)

Zyra.addEventHandler("database:loaded", function()
  local rows = MySQL.query.await("SELECT * FROM zyra_admin_zones")

  for _, zone in ipairs(rows) do
    zone.points = json.decode(zone.points)
    zone.metadata = json.decode(zone.metadata)
    zone.rgba = json.decode(zone.rgba)
    createZone(zone)
  end
end)