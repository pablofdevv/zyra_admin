CustomFunctions = {
  buttons = {},
  offlineButtons = {},
  quickActions = {},
  quickToggles = {}
}

RegisterNuiCallback("custom_functions:get", function(data, callback)
  callback(CustomFunctions)
end)

local function hasAddonPermission(permission, callback)
  if permission and not HasPermission(permission, true, true) then
    callback(false)
    return false
  end

  return true
end

local function callbackDefault(result)
  if result == nil then
    return true
  end

  return result
end

function RegisterAddonButton(name, label, icon, color, handler, permission)
  RegisterNuiCallback("custom_functions:button:" .. name, function(data, callback)
    if not hasAddonPermission(permission, callback) then
      return
    end

    local function serverCallback(...)
      return Zyra.callbackSync("custom_functions:callback:" .. name, false, data, ...)
    end

    local ok, result = pcall(handler, data, serverCallback)
    if not ok then
      Zyra.print.error("ERROR inside client custom function handler", name)
      Zyra.print.error(result)
      callback(false)
      return
    end

    callback(callbackDefault(result))
  end)

  CustomFunctions.buttons[#CustomFunctions.buttons + 1] = {
    name = name,
    label = label,
    icon = icon,
    color = color
  }
end

function RegisterOfflineAddonButton(name, label, icon, color, handler, permission)
  RegisterNuiCallback("custom_functions:offline_button:" .. name, function(data, callback)
    if not hasAddonPermission(permission, callback) then
      return
    end

    local function serverCallback(...)
      return Zyra.callbackSync("custom_functions:offline_callback:" .. name, false, data, ...)
    end

    local ok, result = pcall(handler, data, serverCallback)
    if not ok then
      Zyra.print.error("ERROR inside client offline custom function handler", name)
      Zyra.print.error(result)
      callback(false)
      return
    end

    callback(callbackDefault(result))
  end)

  CustomFunctions.offlineButtons[#CustomFunctions.offlineButtons + 1] = {
    name = name,
    label = label,
    icon = icon,
    color = color
  }
end

local statisticBlocks = {}

function RegisterAddonStatisticBlocks(blocks)
  for _, block in ipairs(blocks) do
    statisticBlocks[#statisticBlocks + 1] = block
  end
end

RegisterNuiCallback("custom_functions:statistic_blocks:get", function(data, callback)
  Zyra.callbackAsync("custom_functions:statistic_blocks:get", false, function(result)
    callback(result)
  end, statisticBlocks)
end)

function RegisterQuickAction(name, label, icon, color, handler, permission)
  CustomFunctions.quickActions[#CustomFunctions.quickActions + 1] = {
    name = name,
    label = label,
    icon = icon,
    color = color
  }

  RegisterNuiCallback("custom_functions:quick_action:" .. name, function(data, callback)
    if not hasAddonPermission(permission, callback) then
      return
    end

    callback(true)

    local ok, errorMessage = pcall(handler, data)
    if not ok then
      Zyra.print.error("Error while executing custom quick action", name)
      Zyra.print.error(errorMessage)
    end
  end)
end

function RegisterQuickToggle(name, label, icon, color, handler, permission)
  CustomFunctions.quickToggles[#CustomFunctions.quickToggles + 1] = {
    name = name,
    label = label,
    icon = icon,
    color = color
  }

  RegisterNuiCallback("custom_functions:quick_toggle:" .. name, function(data, callback)
    if not hasAddonPermission(permission, callback) then
      return
    end

    local ok, result = pcall(handler)
    if not ok then
      Zyra.print.error("Error while executing custom quick toggle", name)
      Zyra.print.error(result)
      callback(false)
      return
    end

    callback(result)
  end)
end

function RegisterAddons(addons)
  for _, addon in ipairs(addons) do
    if addon.type == "button" then
      RegisterAddonButton(addon.name, addon.label, addon.icon, addon.color, addon.handler, addon.permission)
    elseif addon.type == "offline_button" then
      RegisterOfflineAddonButton(addon.name, addon.label, addon.icon, addon.color, addon.handler, addon.permission)
    elseif addon.type == "quick_action" then
      CustomFunctions.quickActions[#CustomFunctions.quickActions + 1] = {
        name = addon.name,
        label = addon.label,
        icon = addon.icon,
        color = addon.color,
        options = addon.options
      }

      RegisterNuiCallback("custom_functions:quick_action:" .. addon.name, function(data, callback)
        if not hasAddonPermission(addon.permission, callback) then
          return
        end

        callback(true)

        local ok, errorMessage = pcall(addon.handler, data.target, data.option)
        if not ok then
          Zyra.print.error("Error while executing custom quick action", addon.name)
          Zyra.print.error(errorMessage)
        end
      end)
    elseif addon.type == "quick_toggle" then
      CustomFunctions.quickToggles[#CustomFunctions.quickToggles + 1] = {
        name = addon.name,
        label = addon.label,
        icon = addon.icon,
        color = addon.color,
        options = addon.options
      }

      RegisterNuiCallback("custom_functions:quick_toggle:" .. addon.name, function(data, callback)
        if not hasAddonPermission(addon.permission, callback) then
          return
        end

        local ok, result = pcall(addon.handler, data.option)
        if not ok then
          Zyra.print.error("Error while executing custom quick toggle", addon.name)
          Zyra.print.error(result)
          callback(false)
          return
        end

        callback(result)
      end)
    end
  end
end