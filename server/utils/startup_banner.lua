--[[
  Zyra Admin — startup console banner (server)
]]

if not IsDuplicityVersion() then return end

CreateThread(function()
  Wait(1500)

  local resourceName = GetCurrentResourceName()
  local version = GetResourceMetadata(resourceName, "version", 0)
    or GetResourceMetadata(resourceName, "Version", 0)
    or "1.0.0"

  local framework = "UNKNOWN"
  if Framework and Framework.name then
    framework = tostring(Framework.name):upper()
  elseif GetResourceState("qbx_core") == "started" then
    framework = "QBX"
  elseif GetResourceState("qb-core") == "started" then
    framework = "QBCORE"
  elseif GetResourceState("es_extended") == "started" then
    framework = "ESX"
  elseif GetResourceState("ox_core") == "started" then
    framework = "OX"
  end

  local inventory = "—"
  if Config and Config.inventory then
    if Config.inventory.auto_detect then
      if GetResourceState("ox_inventory") == "started" then
        inventory = "OX_INVENTORY"
      elseif GetResourceState("qb-inventory") == "started" then
        inventory = "QB-INVENTORY"
      elseif GetResourceState("qs-inventory") == "started" then
        inventory = "QS-INVENTORY"
      else
        inventory = "AUTO"
      end
    elseif Config.inventory.name and Config.inventory.name ~= "" then
      inventory = tostring(Config.inventory.name):upper()
    end
  end

  local locale = "—"
  if Config and Config.locales and Config.locales.lang then
    locale = tostring(Config.locales.lang):upper()
  end

  local function cell(value, width)
    value = tostring(value or "")
    if #value > width then
      return value:sub(1, width)
    end
    return value .. string.rep(" ", width - #value)
  end

  print("^2[zyra_admin] started^7")
end)
