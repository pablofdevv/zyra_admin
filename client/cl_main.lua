-- Fast Native & Upvalue Localizations (FiveM High-Performance Optimization)
local GetPlayerPed = GetPlayerPed
local PlayerPedId = PlayerPedId
local PlayerId = PlayerId
local DoesEntityExist = DoesEntityExist
local GetPlayerServerId = GetPlayerServerId
local GetActivePlayers = GetActivePlayers
local GetPlayerName = GetPlayerName
local HasEntityClearLosToEntity = HasEntityClearLosToEntity
local GetEntityCoords = GetEntityCoords
local GetEntityHeading = GetEntityHeading
local CreateMpGamerTag = CreateMpGamerTag
local RemoveMpGamerTag = RemoveMpGamerTag
local SetMpGamerTagsVisibleDistance = SetMpGamerTagsVisibleDistance
local SetMpGamerTagVisibility = SetMpGamerTagVisibility
local SetMpGamerTagHealthBarColor = SetMpGamerTagHealthBarColor
local SetMpGamerTagAlpha = SetMpGamerTagAlpha
local SetMpGamerTagColour = SetMpGamerTagColour
local SetEntityInvincible = SetEntityInvincible
local SetPlayerInvincible = SetPlayerInvincible
local SetEntityCanBeDamaged = SetEntityCanBeDamaged
local SetPedCanRagdoll = SetPedCanRagdoll
local SetEntityProofs = SetEntityProofs
local SetEntityHealth = SetEntityHealth
local GetEntityMaxHealth = GetEntityMaxHealth
local ClearPedBloodDamage = ClearPedBloodDamage
local SetEntityVisible = SetEntityVisible
local SetLocalPlayerVisibleLocally = SetLocalPlayerVisibleLocally
local SetEntityAlpha = SetEntityAlpha
local ResetEntityAlpha = ResetEntityAlpha
local IsPedInAnyVehicle = IsPedInAnyVehicle
local GetVehiclePedIsIn = GetVehiclePedIsIn
local Wait = Wait

xpcall(function()
    require("config.custom_functions.client")
end, function(errorMessage)
    Zyra.print.error("Error loading client custom functions")
    Zyra.print.error(errorMessage)
end)

require("config.commands.cl_commands")
require("config.logging.cl_logs")

local tickHandlers = {}
local playerNamesEnabled = false
local gamerTags = {}
local flagLabels = {}

function HasPermission(permission, requireDuty, notify)
    if type(requireDuty) ~= "boolean" then
        requireDuty = false
    end

    if type(notify) ~= "boolean" then
        notify = true
    end

    return Zyra.callbackSync("checkPermission", false, permission, requireDuty, notify)
end

exports("hasPermission", function(permission, notify)
    return HasPermission(permission, false, notify)
end)

local function setDutyState(onDuty)
    LocalPlayer.state:set("staff_duty", onDuty, true)
    TriggerEvent("staff:duty", onDuty)

    if Config.default_duty and onDuty then
        FetchNui("open_duty", {
            source = Zyra.cache.serverId,
            onDuty = onDuty
        })
    end
end

Zyra.registerNetEventStrict("staff:duty", setDutyState)

function RefreshDutyState()
    Zyra.callbackAsync("staff:getDuty", false, setDutyState, Zyra.cache.serverId)
end

AddEventHandler("onResourceStart", function(resourceName)
    if resourceName == GetCurrentResourceName() then
        RefreshDutyState()
    end
end)

RegisterNuiCallback("getConfig", function(_, cb)
    cb(Config)
end)

RegisterNuiCallback("getLocales", function(_, cb)
    cb(Locales)
end)

local function clearGamerTags()
    for _, data in pairs(gamerTags) do
        RemoveMpGamerTag(data.tag)
    end

    gamerTags = {}
    lastTagFormat = nil
    lastStaffTagFormat = nil
end

function TogglePlayerNames(enabled)
    clearGamerTags()

    if type(enabled) == "boolean" then
        playerNamesEnabled = enabled
    else
        playerNamesEnabled = not playerNamesEnabled
    end

end

for _, flag in ipairs(Config.flags) do
    flagLabels[flag.id] = flag.label
end

local function applyTagTemplate(template, replacements)
    local output = template

    for token, value in pairs(replacements) do
        value = value or ""
        value = value:gsub("%%", "%%%%")
        output = output:gsub(token, value)
    end

    output = output:gsub("%s+", " ")
    return output:match("^%s*(.-)%s*$")
end

AddEventHandler("zyra_admin:refreshGamerTags", clearGamerTags)

AddStateBagChangeHandler(nil, "zyra_admin_flag", function(bagName)
    local player = GetPlayerFromStateBagName(bagName)
    if not player or player < 0 then
        return
    end

    local ped = GetPlayerPed(player)
    if gamerTags[ped] then
        RemoveMpGamerTag(gamerTags[ped].tag)
        gamerTags[ped] = nil
    end
end)

Zyra.registerNetEventStrict("staff:groupLabelUpdate", function(data)
    if type(data) ~= "table" or not data.group then
        return
    end

    for _, player in ipairs(GetActivePlayers()) do
        local serverId = GetPlayerServerId(player)
        if Player(serverId).state.zyra_admin_staff_group == data.group then
            local ped = GetPlayerPed(player)
            if gamerTags[ped] then
                RemoveMpGamerTag(gamerTags[ped].tag)
                gamerTags[ped] = nil
            end
        end
    end
end)

local function getStaffTagFormat()
    if UserConfig._staff_tag_locked and UserConfig._staff_tag_format then
        return UserConfig._staff_tag_format
    end

    return UserConfig.staff_tag_format or UserConfig._staff_tag_format or "{group} [{svid}] {name}"
end

local function removeTagForPed(ped)
    if gamerTags[ped] then
        RemoveMpGamerTag(gamerTags[ped].tag)
        gamerTags[ped] = nil
    end
end

local function updateGamerTags()
    SetMpGamerTagsVisibleDistance(UserConfig.show_names_ranges)

    local staffTagFormat = getStaffTagFormat()
    if UserConfig.tag_format ~= lastTagFormat or staffTagFormat ~= lastStaffTagFormat then
        clearGamerTags()
        lastTagFormat = UserConfig.tag_format
        lastStaffTagFormat = staffTagFormat
    end

    for _, player in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(player)
        local pedExists = DoesEntityExist(ped)
        local serverId = GetPlayerServerId(player)
        local state = Player(serverId).state
        local flag = state.zyra_admin_flag
        local flagPrefix = ""

        if flag and flagLabels[flag] then
            flagPrefix = flagLabels[flag] .. " | "
        end

        local showStaffTag = state.zyra_admin_show_tag == true
        local existingTag = gamerTags[ped]
        if existingTag and (existingTag.last_flag ~= flag or existingTag.last_show_tag ~= showStaffTag) then
            removeTagForPed(ped)
            existingTag = nil
        end

        local isSpectating = state.zyra_admin_is_spectating == true
        if not existingTag and not isSpectating then
            local groupLabel = state.zyra_admin_staff_group_label
            local groupColor = state.zyra_admin_staff_group_color or 0
            local shouldShow = playerNamesEnabled or showStaffTag
            local playerName = GetPlayerName(player)

            if shouldShow and pedExists and HasEntityClearLosToEntity(Zyra.cache.ped, ped, 17) then
                local distance = #(GetEntityCoords(Zyra.cache.ped) - GetEntityCoords(ped))
                if distance then
                    local template = showStaffTag and staffTagFormat or (UserConfig.tag_format or "{group} [{svid}] {name}")
                    local label = flagPrefix .. applyTagTemplate(template, {
                        ["{group}"] = groupLabel or "",
                        ["{svid}"] = tostring(serverId),
                        ["{name}"] = playerName,
                        ["{char_name}"] = state.zyra_admin_char_name or "",
                        ["{charId}"] = state.zyra_admin_char_id or "",
                    })

                    local tag = CreateMpGamerTag(ped, label, false, false, groupLabel or "", 0)
                    gamerTags[ped] = {
                        tag = tag,
                        last_flag = flag,
                        last_show_tag = showStaffTag,
                    }

                    SetMpGamerTagVisibility(tag, 0, true)

                    if playerNamesEnabled then
                        SetMpGamerTagVisibility(tag, 2, true)
                        SetMpGamerTagHealthBarColor(tag, 25)
                        SetMpGamerTagAlpha(tag, 2, 255)
                    end

                    if groupColor then
                        SetMpGamerTagColour(tag, 0, groupColor)
                    end
                end
            end
        elseif existingTag then
            local shouldKeep = playerNamesEnabled or (showStaffTag and not isSpectating)
            if shouldKeep then
                existingTag.last_flag = flag
                existingTag.last_show_tag = showStaffTag
            else
                removeTagForPed(ped)
            end
        end
    end
end

tickHandlers.gamerTag = updateGamerTags

local godModeEnabled = false
local godModeInterval = 0

function IsGodMode()
    return godModeEnabled
end

local function applyGodModeToPed(ped, enabled)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return
    end

    SetEntityInvincible(ped, enabled)
    SetPlayerInvincible(PlayerId(), enabled)
    SetEntityCanBeDamaged(ped, not enabled)
    SetPedCanRagdoll(ped, not enabled)

    if enabled then
        SetEntityProofs(ped, true, true, true, true, true, true, true, true)
        SetEntityHealth(ped, GetEntityMaxHealth(ped))
        ClearPedBloodDamage(ped)
    else
        SetEntityProofs(ped, false, false, false, false, false, false, false, false)
    end
end

function ToggleGodMode(enabled)
    if type(enabled) == "boolean" then
        godModeEnabled = enabled
    else
        godModeEnabled = not godModeEnabled
    end

    Zyra.clearInterval(godModeInterval)
    LocalPlayer.state:set("zyra_admin:player:godmode", godModeEnabled, true)

    if godModeEnabled then
        applyGodModeToPed(PlayerPedId(), true)
        godModeInterval = Zyra.setInterval(function()
            applyGodModeToPed(PlayerPedId(), true)
        end, 0)
    else
        applyGodModeToPed(PlayerPedId(), false)
    end
end

local invisibleEnabled = false
local invisibleInterval = 0

function ToggleInvisibility(enabled)
    if type(enabled) == "boolean" then
        invisibleEnabled = enabled
    else
        invisibleEnabled = not invisibleEnabled
    end

    Zyra.clearInterval(invisibleInterval)

    if invisibleEnabled then
        SetEntityVisible(Zyra.cache.ped, false, false)
        invisibleInterval = Zyra.setInterval(function()
            SetEntityVisible(Zyra.cache.ped, false, false)
            SetLocalPlayerVisibleLocally(true)
            SetEntityAlpha(Zyra.cache.ped, 200, false)
        end, 0)
    else
        SetEntityVisible(Zyra.cache.ped, true, false)
        ResetEntityAlpha(Zyra.cache.ped)
    end
end

local entityInspectorEnabled = false
local entityInspectorInterval = 0

function ToggleEntityInspector(enabled)
    if type(enabled) == "boolean" then
        entityInspectorEnabled = enabled
    else
        entityInspectorEnabled = not entityInspectorEnabled
    end

    Zyra.clearInterval(entityInspectorInterval)
    FetchNui("toggleEntityInspector", entityInspectorEnabled)

    if entityInspectorEnabled then
        entityInspectorInterval = StartEntityInspector()
    end
end

local headLightEnabled = false
local headLightInterval = 0
local remoteHeadLights = {}

local function drawHeadLight(entity)
    if not DoesEntityExist(entity) then
        return
    end

    local coords = GetEntityCoords(entity)
    DrawLightWithRange(coords.x, coords.y, coords.z, 255, 255, 255, 100.0, 10.0)
end

local function hasAnyHeadLightEnabled()
    if headLightEnabled then
        return true
    end

    for _, enabled in pairs(remoteHeadLights) do
        if enabled then
            return true
        end
    end

    return false
end

local function drawRemoteHeadLights()
    for player, enabled in pairs(remoteHeadLights) do
        if enabled then
            local ped = GetPlayerPed(player)
            if DoesEntityExist(ped) then
                drawHeadLight(ped)
            else
                remoteHeadLights[player] = nil
            end
        end
    end
end

local function refreshHeadLightInterval()
    if hasAnyHeadLightEnabled() then
        if headLightInterval == 0 then
            headLightInterval = Zyra.setInterval(drawRemoteHeadLights)
        end
    elseif headLightInterval ~= 0 then
        Zyra.clearInterval(headLightInterval)
        headLightInterval = 0
    end
end

function ToggleHeadLight(enabled)
    if type(enabled) == "boolean" then
        headLightEnabled = enabled
    else
        headLightEnabled = not headLightEnabled
    end

    LocalPlayer.state:set("zyra_admin.headlight", headLightEnabled, true)
    refreshHeadLightInterval()
end

AddStateBagChangeHandler("zyra_admin.headlight", nil, function(bagName, _, value)
    local player = GetPlayerFromStateBagName(bagName)
    remoteHeadLights[player] = value == true

    if not value then
        remoteHeadLights[player] = nil
    end

    refreshHeadLightInterval()
end)

local thermalVisionEnabled = false

function ToggleThermalVision(enabled)
    if type(enabled) == "boolean" then
        thermalVisionEnabled = enabled
    else
        thermalVisionEnabled = not thermalVisionEnabled
    end

    tickHandlers.thermalVision = nil
    LocalPlayer.state:set("zyra_admin.thermal_vision", thermalVisionEnabled, true)

    if thermalVisionEnabled then
        SetSeethrough(true)
        tickHandlers.thermalVision = function()
            SetSeethrough(true)
        end
    else
        SetSeethrough(false)
    end
end

local nightVisionEnabled = false

function ToggleNightVision(enabled)
    if type(enabled) == "boolean" then
        nightVisionEnabled = enabled
    else
        nightVisionEnabled = not nightVisionEnabled
    end

    tickHandlers.nightVision = nil
    LocalPlayer.state:set("zyra_admin.night_vision", nightVisionEnabled, true)

    if nightVisionEnabled then
        SetNightvision(true)
        tickHandlers.nightVision = function()
            SetNightvision(true)
        end
    else
        SetNightvision(false)
    end
end

local infiniteAmmoEnabled = false

function ToggleInfiniteAmmo(enabled)
    if type(enabled) == "boolean" then
        infiniteAmmoEnabled = enabled
    else
        infiniteAmmoEnabled = not infiniteAmmoEnabled
    end

    tickHandlers.infiniteAmmo = nil
    LocalPlayer.state:set("zyra_admin.infinite_ammo", infiniteAmmoEnabled, true)

    if infiniteAmmoEnabled then
        SetPedInfiniteAmmoClip(Zyra.cache.ped, true)
        tickHandlers.infiniteAmmo = function()
            local hasWeapon, weaponHash = GetCurrentPedWeapon(Zyra.cache.ped, true)
            if hasWeapon and GetAmmoInPedWeapon(Zyra.cache.ped, weaponHash) == 0 then
                local ammoType = GetPedAmmoTypeFromWeapon(Zyra.cache.ped, weaponHash)
                AddAmmoToPedByType(Zyra.cache.ped, ammoType, 1)
                RefillAmmoInstantly(Zyra.cache.ped)
            end

            SetPedInfiniteAmmoClip(Zyra.cache.ped, true)
        end
    else
        SetPedInfiniteAmmoClip(Zyra.cache.ped, false)
    end
end

local superJumpEnabled = false
local superJumpInterval = 0

function ToggleSuperJump(enabled)
    if type(enabled) == "boolean" then
        superJumpEnabled = enabled
    else
        superJumpEnabled = not superJumpEnabled
    end

    Zyra.clearInterval(superJumpInterval)
    LocalPlayer.state:set("zyra_admin.super_jump", superJumpEnabled, true)

    if superJumpEnabled then
        local staminaTicks = 0
        superJumpInterval = Zyra.setInterval(function()
            staminaTicks = staminaTicks + 1
            if staminaTicks > 200 then
                RestorePlayerStamina(Zyra.cache.playerId, 100.0)
                staminaTicks = 0
            end

            SetPedMoveRateOverride(Zyra.cache.ped, 1.0)
            SetSuperJumpThisFrame(Zyra.cache.playerId)
        end, 0)
    end
end

local showCoordsEnabled = false
local showCoordsInterval = 0

function ToggleShowCoords(enabled)
    if type(enabled) == "boolean" then
        showCoordsEnabled = enabled
    else
        showCoordsEnabled = not showCoordsEnabled
    end

    Zyra.clearInterval(showCoordsInterval)

    if showCoordsEnabled then
        FetchNui("showCoords", true)
        showCoordsInterval = Zyra.setInterval(function()
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            FetchNui("coordsUpdate", {
                x = coords.x,
                y = coords.y,
                z = coords.z,
                w = GetEntityHeading(ped),
            })
        end, 100)
    else
        FetchNui("showCoords", false)
    end
end

OnStaffDutyToggled(function(enabled)
    if enabled then
        return
    end

    ToggleShowCoords(false)
    TogglePlayerNames(false)
    ToggleEntityInspector(false)
    ToggleInvisibility(false)
    ToggleGodMode(false)
    ToggleSuperJump(false)
    ToggleHeadLight(false)
    ToggleThermalVision(false)
    ToggleNightVision(false)
    ToggleInfiniteAmmo(false)
    ToggleNoclip(false)
end)

Citizen.CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        local heading = GetEntityHeading(ped)

        if coords and heading then
            local previousVehicle = Zyra.cache.vehicle
            Zyra.cache.ped = ped
            Zyra.cache.coords = vector4(coords.x, coords.y, coords.z, heading)

            if IsPedInAnyVehicle(ped, false) then
                Zyra.cache.vehicle = GetVehiclePedIsIn(ped, false)
            else
                Zyra.cache.vehicle = false
            end

            if previousVehicle ~= Zyra.cache.vehicle then
                FetchNui("refreshVehicleInfo", true)
            end
        end

        Wait(300)
    end
end)

CreateThread(function()
    while true do
        for _, handler in pairs(tickHandlers) do
            pcall(handler)
        end

        Wait(1000)
    end
end)

onResourceStop(function()
    if IsScreenFadedOut() then
        DoScreenFadeIn(0)
    end

    for _, data in pairs(gamerTags) do
        RemoveMpGamerTag(data.tag)
    end
end)
