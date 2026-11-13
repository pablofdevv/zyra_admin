local runningCoroutine = nil
local errorWords = {
  "failure",
  "error",
  "not",
  "failed",
  "not safe",
  "invalid",
  "cannot",
  ".lua",
  "server",
  "client",
  "attempt",
  "traceback",
  "stack",
  "function"
}

Zyra.registerNuiServer("developer:runCode:server")

RegisterNuiCallback("developer:runCode:client", function(data, callback)
  if not HasPermission("developer.execute") then
    callback(false)
    return
  end

  if runningCoroutine and coroutine.status(runningCoroutine) ~= "dead" then
    coroutine.close(runningCoroutine)
  end

  local codePrefix = [[
local oldTrace = Citizen.Trace
local errorWords = ...
local function reportError(...)
  FetchNui("developer:client_error", ...)
end

Citizen.Trace = function(...)
  oldTrace(...)

  if type(...) == "string" then
    local args = string.lower(...)
    for _, word in ipairs(errorWords) do
      if string.find(args, word) then
        reportError(...)
        return
      end
    end
  end
end

]]

  data.code = codePrefix .. data.code
  callback(true)

  local chunk, loadError = load(data.code, "zyra_admin_developer_code", "bt", _ENV)
  if chunk then
    runningCoroutine = coroutine.create(function()
      chunk(errorWords)
    end)
    coroutine.resume(runningCoroutine)

    Zyra.notify(Locales.success, Locales.code_executed_successfully, 5000, "success")
    return
  end

  if loadError then
    Zyra.print.error(loadError)
  end
end)