function RegisterAddonCallback(name, handler, permission)
  Zyra.registerServerCallback("custom_functions:callback:" .. name, function(playerSource, ...)
    if permission and not HasPermission(playerSource, permission, false, true) then
      Zyra.print.error("Permission denied for addon callback", name, "required permission:", permission, "source:", playerSource)
      return false
    end

    local ok, result = pcall(handler, playerSource, ...)
    if not ok then
      Zyra.print.error("ERROR DURING Server custom function handler", name)
      Zyra.print.error(result)
      return false
    end

    return result
  end)
end

function RegisterOfflineAddonCallback(name, handler, permission)
  Zyra.registerServerCallback("custom_functions:offline_callback:" .. name, function(playerSource, target, ...)
    if permission and not HasPermission(playerSource, permission, false, true) then
      Zyra.print.error("Permission denied for offline addon callback", name, "required permission:", permission, "source:", playerSource)
      return false
    end

    if type(target) ~= "table" or not target.charId or not target.uniqueId then
      Zyra.print.error("Invalid offline target for addon callback", name)
      return false
    end

    local ok, result = pcall(handler, playerSource, target, ...)
    if not ok then
      Zyra.print.error("ERROR DURING Server offline custom function handler", name)
      Zyra.print.error(result)
      return false
    end

    return result
  end)
end

local statisticBlockCallbacks = {}

function RegisterAddonStatisticBlocksCallback(name, callback)
  statisticBlockCallbacks[name] = callback
end

local function getCustomStatisticBlocks()
  local blocks = {}

  for name, callback in pairs(statisticBlockCallbacks) do
    local ok, result = pcall(callback, source)

    if ok then
      if result and result.title and result.description and result.value then
        blocks[#blocks + 1] = result
      else
        Zyra.print.error("Invalid result for statistic block:", name)
        Zyra.print.error(result)
        Zyra.print.error("Expected result to be a table with title, description, and value")
      end
    else
      Zyra.print.error("ERROR during custom statistic block callback:", name)
      Zyra.print.error(result)
    end
  end

  return blocks
end

exports("getCustomStatisticBlocks", function()
  return getCustomStatisticBlocks()
end)