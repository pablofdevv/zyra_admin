local runningCoroutines = {}

Zyra.registerNetEvent("developer:runCode:server", function(data)
  local playerSource = source

  if not HasPermission(playerSource, "developer.execute", true, true) then
    return
  end

  local runningCoroutine = runningCoroutines[playerSource]
  if runningCoroutine and coroutine.status(runningCoroutine) ~= "dead" then
    coroutine.close(runningCoroutine)
  end

  local chunk, loadError = load(data.code)
  if chunk then
    runningCoroutines[playerSource] = coroutine.create(chunk)
    coroutine.resume(runningCoroutines[playerSource])

    Zyra.notifyPlayer(playerSource, {
      title = Locales.code_is_running,
      description = Locales.code_executed_successfully,
      type = "success"
    })
    return
  end

  if loadError then
    Zyra.print.error(loadError)
  end
end)