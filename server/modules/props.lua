local function round(value, decimals)
  local multiplier = 10 ^ decimals
  return math.floor(value * multiplier) / multiplier
end

local function roundVector3(coords)
  return {
    x = round(coords.x, 2),
    y = round(coords.y, 2),
    z = round(coords.z, 2)
  }
end

Zyra.registerServerCallback("props:get", function()
  local rows = MySQL.rawExecute.await("SELECT * FROM zyra_admin_props")
  local props = {}

  if not rows then
    return {}
  end

  for _, row in ipairs(rows) do
    props[#props + 1] = {
      coords = {
        x = row.x,
        y = row.y,
        z = row.z
      },
      rotation = {
        x = row.rx,
        y = row.ry,
        z = row.rz
      },
      type = row.type,
      plate = row.plate,
      metadata = json.decode(row.metadata or "{}"),
      model = row.model,
      id = row.id,
      name = row.name
    }
  end

  return props
end)

Zyra.registerNetEvent("props:create", function(data)
  local playerSource = source

  if not HasPermission(playerSource, "props.create", true, true) then
    return
  end

  data.metadata = data.metadata or {}

  local coords = roundVector3(data.coords)
  local rotation = roundVector3(data.rotation)
  local id = MySQL.insert.await(
    "INSERT INTO zyra_admin_props (x, y, z,  rx, ry, rz, type, plate, metadata, model, name) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
    {
      coords.x,
      coords.y,
      coords.z,
      rotation.x,
      rotation.y,
      rotation.z,
      data.type,
      data.plate or "",
      json.encode(data.metadata),
      data.model,
      data.name
    }
  )

  if id then
    data.id = id
    data.coords = coords
    data.rotation = rotation
    Zyra.triggerClientEvent("props:created", -1, data)
  end
end)

Zyra.registerServerCallback("props:delete", function(playerSource, propId)
  if not HasPermission(playerSource, "props.create", true, true) then
    return
  end

  MySQL.update.await("DELETE FROM zyra_admin_props WHERE id = ?", { propId })
  Zyra.triggerClientEvent("props:deleted", -1, propId)
end)

Zyra.registerServerCallback("props:update", function(playerSource, data)
  if not HasPermission(playerSource, "props.create", true, true) then
    return
  end

  local coords = roundVector3(data.coords)
  local rotation = roundVector3(data.rotation)
  local updated = MySQL.update.await(
    "UPDATE zyra_admin_props SET x = ?, y = ?, z = ?, rx = ?, ry = ?, rz = ?, type = ?, plate = ?, metadata = ?, model = ?, name = ? WHERE id = ?",
    {
      coords.x,
      coords.y,
      coords.z,
      rotation.x,
      rotation.y,
      rotation.z,
      data.type,
      data.plate or "",
      json.encode(data.metadata),
      data.model,
      data.name,
      data.id
    }
  )

  if updated then
    data.coords = coords
    data.rotation = rotation
    Zyra.triggerClientEvent("props:updated", -1, data)
  end
end)

float = round

RegisterCommand("migratev1props", function()
  print("Migrating props from v1 to v2")

  MySQL.query("SELECT * FROM zyraadmin_misc WHERE type = 'prop'", function(rows)
    print("Found " .. #rows .. " props")

    for _, row in ipairs(rows) do
      local data = json.decode(row.data)
      local propType = data.type

      if propType == "prop" then
        propType = "object"
      end

      MySQL.insert(
        "INSERT INTO zyra_admin_props (x,y,z, rx,ry,rz, type,plate,metadata,model,name) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
        {
          round(data.coords.x, 2),
          round(data.coords.y, 2),
          round(data.coords.z, 2),
          round(data.rotation.x, 2),
          round(data.rotation.y, 2),
          round(data.rotation.z, 2),
          propType,
          "",
          "{}",
          data.modelName,
          data.uuid
        }
      )
    end

    print("Please restart the zyra_admin")
  end)
end, true)