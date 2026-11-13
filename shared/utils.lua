local GetGameTimer = GetGameTimer

function table.tostring(value, name, compact, indent)
  compact = compact or false
  indent = indent or 0

  local padding = string.rep(" ", indent)
  if name then
    padding = padding .. name .. " = "
  end

  if type(value) == "table" then
    local text = padding .. "{" .. (compact and "" or "\n")

    for key, childValue in pairs(value) do
      text = text .. table.tostring(childValue, key, compact, indent + 1) .. "," .. (compact and "" or "\n")
    end

    return text .. string.rep(" ", indent) .. "}"
  end

  if type(value) == "number" then
    return padding .. tostring(value)
  end

  if type(value) == "string" then
    return padding .. string.format("%q", value)
  end

  if type(value) == "boolean" then
    return padding .. (value and "true" or "false")
  end

  return padding .. '"[inserializeable datatype:' .. type(value) .. ']"'
end

function Debounce(callback, delay, immediate)
  local lastRun = 0
  local hasRunImmediate = false

  return function(...)
    local args = table.pack(...)
    local now = GetGameTimer()

    if immediate then
      if not hasRunImmediate then
        callback(table.unpack(args, 1, args.n))
        lastRun = now
        hasRunImmediate = true
      end
      return
    end

    if now - lastRun >= delay then
      callback(table.unpack(args, 1, args.n))
      lastRun = now
      hasRunImmediate = false
    end
  end
end

function Throttle(callback, delay)
  local lastRun = 0

  return function(...)
    local now = GetGameTimer()
    local args = table.pack(...)

    if now - lastRun >= delay then
      callback(table.unpack(args, 1, args.n))
      lastRun = now
    end
  end
end

local function parseVector3(x, y, z)
  x = tonumber(x)
  y = tonumber(y)
  z = tonumber(z)

  if x and y and z then
    return { x = x, y = y, z = z }
  end
end

local function parseVector4(x, y, z, w)
  x = tonumber(x)
  y = tonumber(y)
  z = tonumber(z)
  w = tonumber(w)

  if x and y and z and w then
    return { x = x, y = y, z = z, w = w }
  end
end

function ParseCoordsString(value)
  local x, y, z = string.match(value, "vec3%(%s*(.-)%s*,%s*(.-)%s*,%s*(.-)%s*%)")
  local coords = x and parseVector3(x, y, z)
  if coords then
    return coords
  end

  local w
  x, y, z, w = string.match(value, "vec4%(%s*(.-)%s*,%s*(.-)%s*,%s*(.-)%s*,%s*(.-)%s*%)")
  coords = x and parseVector4(x, y, z, w)
  if coords then
    return coords
  end

  x, y, z = string.match(value, "vector3%(%s*(.-)%s*,%s*(.-)%s*,%s*(.-)%s*%)")
  coords = x and parseVector3(x, y, z)
  if coords then
    return coords
  end

  x, y, z, w = string.match(value, "vector4%(%s*(.-)%s*,%s*(.-)%s*,%s*(.-)%s*,%s*(.-)%s*%)")
  coords = x and parseVector4(x, y, z, w)
  if coords then
    return coords
  end

  local optionalComma
  x, y, z, optionalComma, w = string.match(value, "%[%s*(.-)%s*,%s*(.-)%s*,%s*(.-)%s*(,%s*(.-)%s*)?%]")
  if x then
    coords = optionalComma and parseVector4(x, y, z, w) or parseVector3(x, y, z)
    if coords then
      return coords
    end
  end

  x, y, z, optionalComma, w = string.match(value, "%{%s*x:%s*(.-)%s*,%s*y:%s*(.-)%s*,%s*z:%s*(.-)%s*(,%s*w:%s*(.-)%s*)?%}")
  if x then
    coords = optionalComma and parseVector4(x, y, z, w) or parseVector3(x, y, z)
    if coords then
      return coords
    end
  end

  return nil
end

local maxGroundSearchZ = 800.0

function FindZCoord(x, y)
  local found, groundZ = GetGroundZFor_3dCoord(x, y, maxGroundSearchZ, false)
  if found then
    return groundZ
  end

  found, groundZ = GetGroundZFor_3dCoord(x, y, 0.0, false)
  if found then
    return groundZ
  end

  for z = 0, maxGroundSearchZ, 25.0 do
    SetFocusPosAndVel(x, y, z, 0, 0, 0)

    found, groundZ = GetGroundZFor_3dCoord(x, y, z, false)
    if found then
      ClearFocus()
      return groundZ
    end
  end

  ClearFocus()
  return 0.0
end