--[[

Use this file to create custom callbacks for the client defined logic in the custom_functions/client.lua file.

---@param source number
---@vararg any
RegisterAddonCallback("name",function(source, ...)
    -- Your code here
end)


]]



RegisterAddonCallback("custom_button_1", function(source, target, argument1)
    print("custom_button_1: source:", source)
    print("custom_button_1: target:", target)
    print("custom_button_1: argument1:", argument1)

    return true
end)

--- Offline Addon Callback: paired with a `type = "offline_button"` addon in client.lua
--- target is { charId, uniqueId, name, identifiers } - the player is NOT in the server.
--- Always validate inputs and enforce permissions/duty before mutating data.
RegisterOfflineAddonCallback("example_offline_button", function(source, target)
    print("example_offline_button: staff source:", source)
    print("example_offline_button: target charId:", target.charId, "uniqueId:", target.uniqueId)
    -- e.g. MySQL.update.await('DELETE FROM inventory WHERE charId = ?', { target.charId })
    return true
end)

--- Custom Statistic Blocks

RegisterAddonStatisticBlocksCallback("test_block_1", function(source)
    return {
        title = "Test Title",
        value = 100,
        description = "Test Description",
        formatToCash = true -- if you want the value to be formatted to cash, set this to true, make the value a number
    }
end)
local function healZyraTarget(target)
    target = tonumber(target)
    if not target or not GetPlayerName(tostring(target)) then
        return false
    end


    if GetResourceState('qbx_core') == 'started' then
        local ok, player = pcall(function()
            return exports.qbx_core:GetPlayer(target)
        end)

        if ok and player and player.Functions then
            player.Functions.SetMetaData('health', 200)
            player.Functions.SetMetaData('hunger', 100)
            player.Functions.SetMetaData('thirst', 100)
            TriggerClientEvent('hud:client:UpdateNeeds', target, 100, 100)
        end
    end

    TriggerClientEvent('zyra_admin:customForceHeal', target)
    return true
end

RegisterAddonCallback('example_quick_action', function(source, target, option)
    if option == 'everyone' then
        local healed = 0
        for _, playerId in ipairs(GetPlayers()) do
            if healZyraTarget(playerId) then
                healed = healed + 1
            end
        end
        return healed > 0
    end

    if option == 'self' then
        return healZyraTarget(source)
    end

    return healZyraTarget(target)
end, 'player.heal')
