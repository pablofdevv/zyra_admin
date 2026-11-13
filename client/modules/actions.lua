-- Upvalue localizations for performance
local RegisterNuiCallback = RegisterNuiCallback
local GetDisplayNameFromVehicleModel = GetDisplayNameFromVehicleModel
local GetLabelText = GetLabelText
local PlayerPedId = PlayerPedId
local GetVehiclePedIsIn = GetVehiclePedIsIn
local SetEntityCoords = SetEntityCoords
local SetEntityHeading = SetEntityHeading
local GetEntityHeading = GetEntityHeading
local NetworkGetEntityFromNetworkId = NetworkGetEntityFromNetworkId
local pcall = pcall
local type = type
local setmetatable = setmetatable

local function registerActionCallback(eventName, clientHandler, netHandler)
    RegisterNuiCallback(eventName, function(data, cb)
        local responded = false

        local function finish(result)
            if responded then
                return
            end

            responded = true
            cb(result)
        end

        local result = Zyra.callbackSync(eventName, false, data)

        if not result then
            finish(false)
            return
        end

        if type(clientHandler) == "function" then
            local ok = pcall(clientHandler, result, finish, data)
            if not ok then
                finish(false)
            elseif not responded then
                finish(result)
            end
        else
            finish(result)
        end
    end)

    if netHandler then
        Zyra.registerNetEventStrict(eventName, netHandler)
    end
end

local vehicleNames = setmetatable({}, {
    __index = function(cache, model)
        local name = GetDisplayNameFromVehicleModel(model):lower()
        local label = GetLabelText(name)
        cache[model] = {
            name = name,
            label = label,
        }
        return cache[model]
    end,
})

for _, modelName in ipairs(GetAllVehicleModels()) do
    local label = GetLabelText(modelName)
    rawset(vehicleNames, joaat(modelName), {
        name = modelName,
        label = label ~= "NULL" and label or modelName,
    })
end

function GetVehicleNameFromHash(hash)
    return vehicleNames[hash]
end

local handcuffed = false
local handcuffObject = 0
local handcuffModel = -1521520664

local function maintainHandcuffAnimation()
    while handcuffed do
        local ped = PlayerPedId()
        if not IsPedRagdoll(ped) and not IsPedGettingUp(ped) and not IsEntityPlayingAnim(ped, "mp_arresting", "idle", 3) then
            TaskPlayAnim(ped, "mp_arresting", "idle", 8.0, -8, -1, 49, 0.0, false, false, false)
        end

        DisablePlayerFiring(Zyra.cache.playerId, true)
        DisableControlAction(0, 140, true)
        Wait(0)
    end

    RemoveAnimDict("mp_arresting")
    StopAnimTask(PlayerPedId(), "mp_arresting", "idle", 2.0)
end

function ToggleHandcuffs(enabled)
    local ped = Zyra.cache.ped

    if enabled and not handcuffed then
        SetEnableHandcuffs(ped, true)
        SetEnableBoundAnkles(ped, true)

        RequestModel(handcuffModel)
        while not HasModelLoaded(handcuffModel) do
            Wait(0)
        end

        local coords = GetEntityCoords(ped)
        handcuffObject = CreateObject(handcuffModel, coords.x, coords.y, coords.z, true, true, false)
        SetModelAsNoLongerNeeded(handcuffModel)

        local offset = vector3(0.0, 0.065, -0.011)
        local rotation = vector3(60, 0.0, 70)
        AttachEntityToEntity(
            handcuffObject,
            ped,
            GetPedBoneIndex(ped, 57005),
            offset.x, offset.y, offset.z,
            rotation.x, rotation.y, rotation.z,
            false, true, false, true, 2, true
        )

        RequestAnimDict("mp_arresting")
        while not HasAnimDictLoaded("mp_arresting") do
            Wait(0)
        end

        handcuffed = true
        CreateThread(maintainHandcuffAnimation)
    elseif not enabled and handcuffed then
        if DoesEntityExist(handcuffObject) then
            DeleteObject(handcuffObject)
        end

        SetEnableBoundAnkles(ped, false)
        SetEnableHandcuffs(ped, false)
        handcuffed = false
    end
end

local forwardingActions = {
    "offline_actions:update_character_name",
    "offline_actions:search_players",
    "offline_actions:get_player",
    "offline_actions:get_notes",
    "offline_actions:add_note",
    "offline_actions:delete_note",
    "offline_actions:get_warnings",
    "offline_actions:update_money_account",
    "offline_actions:add_warning",
    "offline_actions:delete_warning",
    "offline_actions:get_bans",
    "offline_actions:add_ban",
    "offline_actions:delete_ban",
    "offline_actions:check_ban_status",
    "offline_actions:jail",
    "offline_actions:un_jail",
    "offline_actions:is_jailed",
    "offline_actions:delete_character",
    "offline_actions:get_inventory",
    "offline_actions:give_item_offline",
    "offline_actions:remove_item_offline",
    "offline_actions:update_vehicle_plate",
    "offline_actions:remove_vehicle",
    "actions:get_flag",
    "actions:set_flag",
    "actions:refresh_player",
    "actions:get_log_counts",
    "actions:get_logs_paginated",
    "actions:get_logs",
    "actions:get_staff_logs_paginated",
    "actions:get_staff_log_counts",
    "actions:get_staff_with_log_counts",
    "actions:get_tasks",
    "actions:update_task_delay",
    "actions:enable_task",
    "actions:disable_task",
    "actions:force_wipe_vehicles",
    "actions:get_health_and_armor",
    "actions:give_armor",
    "actions:update_vehicle_plate",
    "actions:update_vehicle_owner",
    "actions:send_to_garage",
    "actions:remove_vehicle",
    "actions:kick",
    "actions:multi_kick",
    "actions:get_warnings",
    "actions:warn",
    "actions:multi_warn",
    "actions:warn_remove",
    "actions:ban",
    "actions:ban_offline",
    "actions:multi_ban",
    "actions:unban",
    "actions:jail",
    "actions:un_jail",
    "actions:is_jailed",
    "actions:revive_in_circle",
    "actions:delete_note",
    "actions:update_job",
    "actions:routing_bucket",
    "actions:routing_bucket",
    "actions:get_player_ping",
    "actions:get_player_bucket",
    "actions:get_player_accounts",
    "actions:get_ped",
    "actions:delete_character",
    "actions:get_players_inside_vehicle",
    "actions:get_blips",
    "actions:create_blip",
    "actions:update_blip",
    "actions:delete_blip",
    "actions:freeze",
    "actions:multi_freeze",
    "actions:open_inventory",
    "actions:get_stash",
    "actions:get_players_with_item",
    "actions:give_item",
    "actions:remove_item",
    "actions:change_ped_model",
    "actions:give_food_and_water",
    "actions:update_time",
    "actions:update_weather",
    "actions:copy_coords",
    "actions:multi_message",
    "actions:update_money_account",
    "actions:get_jobs",
    "actions:get_gangs",
    "actions:update_gang",
    "actions:teleport_to_player",
    "actions:teleport_bring_player",
    "actions:teleport_last_location",
    "actions:teleport_to_player_vehicle",
    "actions:teleport_seat_in_our_vehicle",
    "actions:multi_teleport_bring_player",
    "actions:multi_teleport_to_coords",
    "actions:multi_teleport_last_location",
    "actions:create_zone",
    "actions:delete_zone",
    "actions:update_zone",
    "actions:get_vehicle_owners",
    "actions:give_vehicle_key",
    "actions:unlock_vehicle_doors_by_plate",
    "actions:remove_vehicle",
    "actions:delete_vehicle_by_entity",
    "actions:show_sprite",
    "actions:show_tag",
    "actions:multi_revive",
    "actions:multi_spawn_vehicle",
    "actions:multi_kill",
    "actions:multi_slap",
}

for _, actionName in ipairs(forwardingActions) do
    registerActionCallback(actionName)
end

local function decorateVehicleRows(rows)
    for _, vehicle in ipairs(rows) do
        local info = vehicleNames[vehicle.model]
        vehicle.name = vehicle.name or info.name
        vehicle.label = info.label or vehicle.label
    end
end

RegisterNuiCallback("offline_actions:get_vehicles", function(data, cb)
    local vehicles = Zyra.callbackSync("offline_actions:get_vehicles", false, data)
    if not vehicles then
        cb(false)
        return
    end

    decorateVehicleRows(vehicles)
    cb(vehicles)
end)

registerActionCallback("actions:control", function(_, cb, target)
    cb(true)

    if not target then
        return
    end

    local player = GetPlayerFromServerId(target)
    while not player do
        Wait(0)
        player = GetPlayerFromServerId(target)
    end

    ClonePedToTarget(GetPlayerPed(player), PlayerPedId())
    FetchNui("toggleSpectateControls", true)
end, function(target)
    CreateThread(function()
        Wait(1250)

        local targetPlayer = GetPlayerFromServerId(target)
        local targetPed = GetPlayerPed(targetPlayer)
        local lastTargetCoords = nil

        NetworkSetInSpectatorMode(true, targetPed)
        NetworkSetInSpectatorModeExtended(true, targetPed, true)
        SetMinimapInSpectatorMode(true, targetPed)

        while LocalPlayer.state.zyra_admin_is_controlled do
            targetPlayer = GetPlayerFromServerId(target)
            if not targetPlayer then
                return
            end

            SetEntityVisible(PlayerPedId(), false, false)
            lastTargetCoords = GetEntityCoords(targetPed)
            Wait(300)
        end

        SetEntityVisible(PlayerPedId(), true, false)
        NetworkSetInSpectatorMode(false, nil)
        NetworkSetInSpectatorModeExtended(false, nil, false)
        SetMinimapInSpectatorMode(false, nil)
        SetEntityVisible(PlayerPedId(), true, false)
        ResetEntityAlpha(PlayerPedId())

        if lastTargetCoords then
            SetEntityCoords(PlayerPedId(), lastTargetCoords.x, lastTargetCoords.y, lastTargetCoords.z, false, false, false, false)
        end
    end)
end)

registerActionCallback("actions:announcment", nil, function(data)
    FetchNui("announcment:received", data)
end)

registerActionCallback("actions:open_clothing_menu", function(_, cb, data)
    if data.target == Zyra.cache.serverId then
        Visibility.hideMenu()
        Visibility.hidePanel()
        TriggerEvent("zyra_admin:client:open_basic_clothing_menu")
    end

    cb(true)
end)

registerActionCallback("actions:reset_ped_model", nil, function()
    Zyra.clothing.loadPlayerSkin()
end)

registerActionCallback("actions:send_message", nil, function(data)
    FetchNui("message_received", data)
end)

RegisterNuiCallback("actions:teleport_to_coords", function(data, cb)
    if not data.coords.z then
        data.coords.z = FindZCoord(data.coords.x, data.coords.y)
    end

    cb(Zyra.callbackSync("actions:teleport_to_coords", false, data))
end)

RegisterNuiCallback("actions:give_vehicle_key_from_nearest_vehicle", function(_, cb)
    local vehicle = Zyra.getNearestVehicle(Zyra.cache.coords, 5.0, true)
    if not vehicle then
        cb(false)
        return
    end

    local plate = GetVehicleNumberPlateText(vehicle)
    cb(Zyra.callbackSync("actions:give_vehicle_key", false, {
        target = Zyra.cache.serverId,
        plate = plate,
    }))
end)

RegisterNuiCallback("actions:unlock_nearest_vehicle_doors", function(_, cb)
    local vehicle = Zyra.getNearestVehicle(Zyra.cache.coords, 5.0, true)
    if not vehicle then
        return cb(true)
    end

    if not HasPermission("vehicles.unlock_doors", true, true) then
        cb(false)
        return
    end

    if not NetworkGetEntityIsNetworked(vehicle) then
        SetVehicleDoorsLocked(vehicle, 1)
        cb(true)
        Zyra.notify(Locales.success, Locales.vehicle_doors_unlocked, 4000, "success")
        return
    end

    Zyra.callbackSync("actions:unlock_vehicle_doors_by_plate", false, {
        target = Zyra.cache.serverId,
        plate = GetVehicleNumberPlateText(vehicle),
    })
    cb(true)
end)

local function fullyRepairVehicle(vehicle)
    SetVehicleFixed(vehicle)
    SetVehicleDeformationFixed(vehicle)
    SetVehicleFuelLevel(vehicle, 100.0)
    SetVehicleUndriveable(vehicle, false)
    SetVehicleEngineOn(vehicle, true, true, false)
    SetVehiclePetrolTankHealth(vehicle, 1000.0)
    SetVehicleOilLevel(vehicle, 100.0)
    SetVehicleDirtLevel(vehicle, 0.0)
    SetVehicleEngineHealth(vehicle, 1000.0)
    SetVehicleBodyHealth(vehicle, 1000.0)
    Zyra.fuel.setFuel(vehicle, 100.0)

    for tyre = 0, 7 do
        SetVehicleTyreFixed(vehicle, tyre)
    end
end

registerActionCallback("actions:inspect_vehicle", nil, function(data)
    local mods = data.mods
    local keepPlate = data.keepPlate
    local requestedPlate = data.plate
    local model = Zyra.requestModel(mods.model)
    local vehicle = Zyra.createVehicle(model)

    if not vehicle then
        return
    end

    while not DoesEntityExist(vehicle) do
        Wait(0)
    end

    if IsPedInAnyVehicle(PlayerPedId(), false) then
        DeleteVehicle(GetVehiclePedIsIn(PlayerPedId(), false))
    end

    TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, -1)
    local spawnedPlate = GetVehicleNumberPlateText(vehicle)
    Zyra.setVehicleMods(vehicle, mods)
    SetVehicleNumberPlateText(vehicle, keepPlate and requestedPlate or spawnedPlate)
    SetModelAsNoLongerNeeded(model)
    Zyra.notify(Locales.success, Locales.vehicle_spawned, 4000, "success")
end)

registerActionCallback("actions:spawn_vehicle", nil, function(data)
    local model = Zyra.requestModel(data.model)
    local vehicle = Zyra.createVehicle(model)

    if not vehicle then
        return
    end

    while not DoesEntityExist(vehicle) do
        Wait(0)
    end

    TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, -1)
    SetVehicleRadioEnabled(vehicle, false)
    SetVehicleEngineOn(vehicle, true, true, false)
    SetVehicleUndriveable(vehicle, false)
    SetVehicleEngineHealth(vehicle, 1000.0)
    SetVehicleBodyHealth(vehicle, 1000.0)
    SetVehicleTyreFixed(vehicle, 0)
    SetVehicleOilLevel(vehicle, 100.0)
    SetVehicleDirtLevel(vehicle, 0.0)
    SetVehicleFixed(vehicle)
    SetVehicleDeformationFixed(vehicle)
    SetVehiclePetrolTankHealth(vehicle, 1000.0)
    SetVehicleDoorsLocked(vehicle, 1)
    Zyra.fuel.setFuel(vehicle, 100.0)

    Zyra.triggerServerEvent("vehicle_spawned", {
        plate = GetVehicleNumberPlateText(vehicle),
        model = model,
        id = data.id,
    })
end)

registerActionCallback("actions:fix_vehicle", nil, function()
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    if vehicle ~= 0 then
        fullyRepairVehicle(vehicle)
    end
end)

registerActionCallback("actions:flip_vehicle", nil, function()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)

    if vehicle == 0 then
        vehicle = Zyra.getNearestVehicle(GetEntityCoords(ped), 5.0, true)
    end

    if not vehicle or vehicle == 0 then
        Zyra.notify(Locales.error, Locales.no_vehicle_nearby, 4000, "error")
        return
    end

    local coords = GetEntityCoords(vehicle)
    SetEntityCoords(vehicle, coords.x, coords.y, coords.z + 0.5, true, false, true, false)
    SetEntityRotation(vehicle, 0.0, 0.0, GetEntityHeading(vehicle), 2, true)
    SetVehicleOnGroundProperly(vehicle)
    SetVehicleUndriveable(vehicle, false)
    SetVehicleEngineOn(vehicle, true, true, false)
end)

registerActionCallback("actions:delete_vehicle", nil, function(data)
    local radius = data.radius
    local coords = GetEntityCoords(PlayerPedId())

    if radius == 0 then
        local vehicle = Zyra.getNearestVehicle(coords, nil, true)
        if not vehicle then
            Zyra.notify(Locales.error, Locales.no_vehicle_nearby, 4000, "error")
            return
        end

        if NetworkGetEntityIsNetworked(vehicle) then
            TriggerServerEvent(data.eventName, { VehToNet(vehicle) })
        else
            SetEntityAsMissionEntity(vehicle, true, true)
            DeleteEntity(vehicle)
        end

        return
    end

    local networkedVehicles = {}
    for _, vehicleData in ipairs(Zyra.getNearbyVehicles(coords, radius, true)) do
        if NetworkGetEntityIsNetworked(vehicleData.vehicle) then
            networkedVehicles[#networkedVehicles + 1] = VehToNet(vehicleData.vehicle)
        else
            SetEntityAsMissionEntity(vehicleData.vehicle, true, true)
            DeleteEntity(vehicleData.vehicle)
        end
    end

    if #networkedVehicles > 0 then
        TriggerServerEvent(data.eventName, networkedVehicles)
    end
end)

registerActionCallback("actions:noclip", nil, function(data, freeFall)
    if type(data) == "table" then
        local updateMenuToggle = type(data.state) ~= "boolean"
        ToggleNoclip(data.state, data.freeFall, updateMenuToggle)
    else
        ToggleNoclip(data, freeFall)
    end
end)

local function registerSelfToggle(eventName, handlerName)
    local function run(data)
        local handler = _G[handlerName]
        if type(handler) ~= "function" then
            return
        end

        if type(data) == "table" then
            handler(data.state)
        else
            handler(data)
        end
    end

    registerActionCallback(eventName, function(_, _, data)
        local target = type(data) == "table" and tonumber(data.target) or nil
        local serverId = tonumber(Zyra.cache.serverId)

        if not target or target == serverId then
            run(data)
        end
    end, run)
end

registerSelfToggle("actions:show_coords", "ToggleShowCoords")
registerSelfToggle("actions:godmode", "ToggleGodMode")
registerSelfToggle("actions:invisibility", "ToggleInvisibility")
registerSelfToggle("actions:entity_inspector", "ToggleEntityInspector")
registerSelfToggle("actions:player_names", "TogglePlayerNames")
registerSelfToggle("actions:head_light", "ToggleHeadLight")
registerSelfToggle("actions:thermal_vision", "ToggleThermalVision")
registerSelfToggle("actions:night_vision", "ToggleNightVision")
registerSelfToggle("actions:infinite_ammo", "ToggleInfiniteAmmo")
registerSelfToggle("actions:super_jump", "ToggleSuperJump")

registerActionCallback("actions:revive", nil, function()
    local ped = Zyra.cache.ped
    SetEntityHealth(ped, GetPedMaxHealth(ped))
    ClearPedBloodDamage(ped)

    if IsEntityDead(ped) then
        NetworkResurrectLocalPlayer(Zyra.cache.coords.x, Zyra.cache.coords.y, Zyra.cache.coords.z, Zyra.cache.coords.w, 0, false)
    end

    ResurrectPed(Zyra.cache.ped)
    SetEntityHealth(Zyra.cache.ped, GetEntityMaxHealth(Zyra.cache.ped))
    ClearPedBloodDamage(Zyra.cache.ped)
    RestorePlayerStamina(PlayerId(), 100.0)
    NetworkResurrectLocalPlayer(Zyra.cache.coords.x, Zyra.cache.coords.y, Zyra.cache.coords.z, Zyra.cache.coords.w, 0, false)
end)

local function ForceHealPlayer()
    local ped = PlayerPedId()
    local maxHealth = math.max(GetEntityMaxHealth(ped), GetPedMaxHealth(ped), 200)

    SetEntityMaxHealth(ped, maxHealth)
    SetEntityHealth(ped, maxHealth)
    ClearPedBloodDamage(ped)
    ResetPedVisibleDamage(ped)
    ClearPedLastDamageBone(ped)
    RestorePlayerStamina(PlayerId(), 100.0)

    if GetResourceState('qbx_medical') == 'started' then
        TriggerEvent('qbx_medical:client:heal', 'full')
    end
end

RegisterNetEvent('zyra_admin:forceHeal', ForceHealPlayer)
registerActionCallback("actions:heal", nil, ForceHealPlayer)

registerActionCallback("actions:kill", nil, function()
    SetEntityHealth(Zyra.cache.ped, 0)
end)

registerActionCallback("actions:handcuff", nil, ToggleHandcuffs)

registerActionCallback("actions:update_ped_model", nil, function(model)
    local modelHash = type(model) == "number" and model or joaat(model)
    if not IsModelInCdimage(modelHash) or not IsModelValid(modelHash) then
        return
    end

    RequestModel(modelHash)
    while not HasModelLoaded(modelHash) do
        Wait(0)
    end

    SetPlayerModel(PlayerId(), modelHash)
    SetModelAsNoLongerNeeded(modelHash)

    if modelHash == joaat("mp_f_freemode_01") or modelHash == joaat("mp_m_freemode_01") then
        SetPedDefaultComponentVariation(PlayerPedId())
    end
end)

registerActionCallback("actions:explosion", nil, function()
    local coords = GetEntityCoords(PlayerPedId())
    AddExplosion(coords.x, coords.y, coords.z, 1, 100.0, true, false, 1.0)
end)

registerActionCallback("actions:burn", nil, function()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)

    StopFireInRange(coords.x, coords.y, coords.z, 8.0)
    StopEntityFire(ped)
    StartEntityFire(ped)

    SetTimeout(5000, function()
        if DoesEntityExist(ped) then
            local currentCoords = GetEntityCoords(ped)
            StopEntityFire(ped)
            StopFireInRange(currentCoords.x, currentCoords.y, currentCoords.z, 12.0)
        end
    end)
end)

registerActionCallback("actions:ragdoll", nil, function()
    SetPedToRagdoll(PlayerPedId(), 1000, 1000, 0, true, true, false)
end)

registerActionCallback("actions:slap", nil, function()
    ApplyForceToEntity(
        PlayerPedId(),
        3,
        math.random(20), math.random(20), 10.0,
        0.0, 0.0, 0.0,
        0,
        false, true, true, false, true
    )
end)

registerActionCallback("actions:spectate", nil, function(data)
    StartSpectating(data.target, vector3(data.coords.x, data.coords.y, data.coords.z))
end)

RegisterNuiCallback("actions:give_vehicle", function(data, cb)
    local modelHash = joaat(data.model)
    Zyra.requestModel(modelHash)

    local vehicle = Zyra.createVehicle(data.model)
    if not vehicle then
        return cb(false)
    end

    SetModelAsNoLongerNeeded(data.model)
    Zyra.fuel.setFuel(vehicle, 100.0)
    SetEntityVisible(vehicle, false, false)

    local mods = Zyra.getVehicleMods(vehicle)
    local vehicleType = GetVehicleType(vehicle)
    DeleteVehicle(vehicle)

    cb(Zyra.callbackSync("actions:give_vehicle", false, {
        target = data.target,
        plate = mods.plate,
        model = data.model,
        mods = mods,
        vehicleType = vehicleType,
    }))
end)

RegisterNuiCallback("actions:get_player_vehicles", function(data, cb)
    local vehicles = Zyra.callbackSync("actions:get_player_vehicles", false, data)
    if not vehicles then
        cb(false)
        return
    end

    decorateVehicleRows(vehicles)
    cb(vehicles)
end)

RegisterNuiCallback("actions:vehicle_give", function(data, cb)
    local target = data.target
    local modelHash = type(data.model) == "number" and data.model or joaat(data.model)

    if not Zyra.isModelValid(modelHash) or not IsModelInCdimage(modelHash) then
        Zyra.notify(Locales.error, Locales.invalid_model, 4000, "error")
        cb(false)
        return
    end

    Zyra.requestModel(modelHash)
    local vehicle = Zyra.createVehicle(data.model)
    if not vehicle then
        cb(false)
        return
    end

    SetModelAsNoLongerNeeded(data.model)
    SetEntityVisible(vehicle, false, false)

    local mods = Zyra.getVehicleMods(vehicle)
    DeleteVehicle(vehicle)
    Zyra.triggerServerEvent("actions:vehicle_give", target, modelHash, mods)
    cb(true)
end)

onResourceStop(function()
    if handcuffed then
        ToggleHandcuffs(false)
    end
end)
