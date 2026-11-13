Zyra = {
  resourceName = GetCurrentResourceName(),
  context = IsDuplicityVersion() and "server" or "client"
}
Zyra = Zyra

Zyra.print = {
  info = function(...)
    print(("[ZYRA] [INFO] %s"):format(...))
  end,

  warning = function(...)
    print(("^3[ZYRA] [WARNING] %s"):format(...))
  end,

  error = function(...)
    print(("^1[ZYRA] [ERROR] %s"):format(...))
  end,

  json = function(data)
    print(json.encode(data, { indent = true }))
  end
}

local function resolveResourcePath(path)
  local resourceName = path:match("@[^%.]+")
  if resourceName then
    local cleanResourceName = resourceName:gsub("@", "")
    local resourcePath = path:sub(#resourceName + 2):gsub("%.", "/")
    return cleanResourceName, resourcePath
  end

  return Zyra.resourceName, path:gsub("%.", "/")
end

local function assertStringPath(path, label)
  if type(path) ~= "string" then
    error(("%s must be a string (received '%s')"):format(label, path), 2)
  end
end

function LoadJson(path)
  assertStringPath(path, "file path")

  local resourceName, resourcePath = resolveResourcePath(path)
  local file = LoadResourceFile(resourceName, ("%s.json"):format(resourcePath))

  if file then
    return json.decode(file)
  end

  error(([[
json file '%s' not found
	no file '@%s/%s.json']]):format(path, resourceName, resourcePath))
end

function Zyra.require(path, env)
  if env ~= nil then
    assert(type(env) == "table", "env must be a table")
  end

  assertStringPath(path, "path")

  local resourceName, resourcePath = resolveResourcePath(path)
  local suffixes = { ".lua", "/init.lua", "" }

  for _, suffix in ipairs(suffixes) do
    local file = LoadResourceFile(resourceName, resourcePath .. suffix)
    if file then
      local chunk = assert(load(file, ("@@%s/%s%s"):format(resourceName, resourcePath, suffix), "t", env or _ENV))

      if type(chunk) == "function" then
        return chunk()
      end

      return chunk
    end
  end

  error(("module '%s' not found"):format(path), 2)
end

local intervals = {}

function Zyra.setInterval(callback, delay, onClear)
  local threadId = 0
  local intervalMs = delay or 0

  Citizen.CreateThreadNow(function(id)
    threadId = id
    intervals[threadId] = true

    while intervals[threadId] do
      Wait(intervalMs)

      if intervals[threadId] then
        callback()
      end
    end

    intervals[threadId] = nil

    if onClear then
      onClear()
    end
  end)

  return threadId
end

function Zyra.setIntervalSync(callback, delay)
  local intervalMs = delay or 0

  Citizen.CreateThreadNow(function()
    local function tick()
      pcall(callback)
      SetTimeout(intervalMs, tick)
    end

    tick()
  end)
end

function SetTimedInterval(callback, delay, duration)
  local intervalId = Zyra.setInterval(callback, delay)

  CreateThread(function()
    Wait(duration)
    Zyra.clearInterval(intervalId)
  end)

  return intervalId
end

function Zyra.clearInterval(intervalId)
  if intervalId then
    intervals[intervalId] = nil
  end
end

Zyra.table = {}
Zyra.array = {}

function Zyra.array.includes(list, value)
  for index = 1, #list do
    if list[index] == value then
      return true
    end
  end
end

Zyra.map = setmetatable({ values = {} }, {
  __len = function(self)
    local count = 0

    for _ in pairs(self.values) do
      count = count + 1
    end

    return count
  end,

  __index = function(self, key)
    return self.values[key]
  end,

  __newindex = function(self, key, value)
    self.values[key] = value
  end
})

function Zyra.map.new(_, initialValues)
  local map = {
    _data = initialValues or {}
  }

  function map:set(key, value)
    self._data[key] = value
  end

  function map:has(key)
    return self._data[key] ~= nil
  end

  function map:get(key)
    return self._data[key]
  end

  function map:delete(key)
    self._data[key] = nil
  end

  function map:clear()
    self._data = {}
  end

  function map:keys()
    local keys = {}

    for key in pairs(self._data) do
      keys[#keys + 1] = key
    end

    return keys
  end

  function map:values()
    local values = {}

    for _, value in pairs(self._data) do
      values[#values + 1] = value
    end

    return values
  end

  function map:forEach(callback)
    for key, value in pairs(self._data) do
      callback(key, value)
    end
  end

  return map
end