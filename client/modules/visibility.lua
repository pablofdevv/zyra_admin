Visibility = {
  open = false,
  menu = nil
}

function Visibility.hidePanel()
  SetNuiFocus(false, false)
  SetNuiFocusKeepInput(false)
  Visibility.open = false
  FetchNui("closePanel")
end

function Visibility.hideMenu()
  SetNuiFocus(false, false)
  SetNuiFocusKeepInput(false)
  Visibility.menu = nil
  Visibility.open = false
  FetchNui("closeMenu")
end

RegisterNuiCallback("closeUi", function(data, callback)
  local intervalId = Zyra.setInterval(DisableFrontendThisFrame)

  SetTimeout(1000, function()
    Zyra.clearInterval(intervalId)
  end)

  SetNuiFocus(false, false)
  SetNuiFocusKeepInput(false)
  Visibility.open = false
  Visibility.menu = nil
  callback(true)
end)

RegisterNuiCallback("toggleNuiInput", function(data, callback)
  if data == "IGNORE" then
    callback(IsNuiFocusKeepingInput())
    return
  end

  local keepingInput = IsNuiFocusKeepingInput()
  SetNuiFocusKeepInput(not keepingInput)
  SetNuiFocus(true, keepingInput)
  callback(keepingInput)
end)

function OpenPanel()
  if Visibility.menu == "menu" then
    return
  end

  if Visibility.open then
    Visibility.open = false
    Visibility.menu = nil
    FetchNui("closePanel")
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
  else
    Visibility.open = true
    Visibility.menu = "panel"
    FetchNui("openPanel")
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(false)

    CreateThread(function()
      Wait(0)
      if Visibility.menu ~= "panel" then return end
      SetNuiFocus(true, true)
      SetNuiFocusKeepInput(false)
      Wait(50)
      if Visibility.menu ~= "panel" then return end
      SetNuiFocus(true, true)
      SetNuiFocusKeepInput(false)
    end)
  end
end

function OpenMenu()
  if Visibility.menu == "panel" then
    return
  end

  if Visibility.open then
    Visibility.open = false
    Visibility.menu = nil
    FetchNui("closeMenu")
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
  else
    Visibility.open = true
    Visibility.menu = "menu"
    FetchNui("openMenu")
    -- Force mouse cursor for NUI clicks (re-assert after frame so CEF picks it up)
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(false)
    FetchNui("hasCursor", true)

    CreateThread(function()
      Wait(0)
      if Visibility.menu ~= "menu" then return end
      SetNuiFocus(true, true)
      SetNuiFocusKeepInput(false)
      FetchNui("hasCursor", true)
      Wait(50)
      if Visibility.menu ~= "menu" then return end
      SetNuiFocus(true, true)
      SetNuiFocusKeepInput(false)
      FetchNui("hasCursor", true)
    end)
  end
end

-- Keep mouse enabled while quick menu is open (ALT still toggles keep-input)
RegisterNuiCallback("zyraEnsureMouse", function(_, callback)
  if Visibility.menu == "menu" and Visibility.open then
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(false)
    FetchNui("hasCursor", true)
  end
  callback(true)
end)

RegisterNuiCallback("zyraEnsurePanelMouse", function(_, callback)
  if Visibility.menu == "panel" and Visibility.open then
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(false)
  end
  callback(true)
end)

Zyra.registerNetEvent("commands:open_panel", function()
  if source ~= 65535 then
    return
  end

  OpenPanel()
end)

Zyra.registerNetEvent("commands:open_menu", function()
  if source ~= 65535 then
    return
  end

  OpenMenu()
end)

exports("hidePanel", function()
  Visibility.hidePanel()
end)

exports("hideMenu", function()
  Visibility.hideMenu()
end)

Zyra.registerNetEvent("Visibility:hidePanel", function()
  Visibility.hidePanel()
end)

Zyra.registerNetEvent("Visibility:hideMenu", function()
  Visibility.hideMenu()
end)