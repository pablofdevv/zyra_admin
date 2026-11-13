local math_floor = math.floor
local DoesEntityExist = DoesEntityExist
local GetEntityCoords = GetEntityCoords
local GetEntityRotation = GetEntityRotation
local GetEntityModel = GetEntityModel
local GetEntityType = GetEntityType
local PlayerPedId = PlayerPedId
local Wait = Wait
local CreateThread = CreateThread

local frozenEntities = {}
local inspectedEntity = nil

local function round(value, decimals)
    local scale = 10 ^ decimals
    return math.floor(value * scale + 0.5) / scale
end

local function roundVector3(value, decimals)
    return {
        x = round(value.x, decimals),
        y = round(value.y, decimals),
        z = round(value.z, decimals),
    }
end

local function roundVector4(value, decimals)
    return {
        x = round(value.x, decimals),
        y = round(value.y, decimals),
        z = round(value.z, decimals),
        w = round(value.w, decimals),
    }
end

local relationshipLabels = {
    ["0"] = "Companion",
    ["1"] = "Respect",
    ["2"] = "Like",
    ["3"] = "Neutral",
    ["4"] = "Dislike",
    ["5"] = "Hate",
    ["255"] = "Pedestrians",
}

local function getRelationshipLabel(value)
    return relationshipLabels[tostring(value)] or "Unknown"
end

local function rotationToDirection(rotation)
    local radians = {
        x = math.pi / 180 * rotation.x,
        y = math.pi / 180 * rotation.y,
        z = math.pi / 180 * rotation.z,
    }

    return {
        x = -math.sin(radians.z) * math.abs(math.cos(radians.x)),
        y = math.cos(radians.z) * math.abs(math.cos(radians.x)),
        z = math.sin(radians.x),
    }
end

local function raycastCamera(distance)
    local camera = false
    if not IsGameplayCamRendering() then
        camera = GetRenderingCam()
    end

    local rotation = camera and GetCamRot(camera, 2) or GetGameplayCamRot(2)
    local origin = camera and GetCamCoord(camera) or GetGameplayCamCoord()
    local direction = rotationToDirection(rotation)
    local destination = {
        x = origin.x + direction.x * distance,
        y = origin.y + direction.y * distance,
        z = origin.z + direction.z * distance,
    }

    local rayHandle = StartShapeTestRay(
        origin.x, origin.y, origin.z,
        destination.x, destination.y, destination.z,
        -1,
        PlayerPedId(),
        0
    )
    local _, hit, hitCoords, _, entity = GetShapeTestResult(rayHandle)

    return hit, hitCoords, entity
end

local skeletonBones = {
    { 0, 11816 },
    { 11816, 24818 },
    { 24818, 57597 },
    { 57597, 39317 },
    { 24818, 45509 },
    { 45509, 52301 },
    { 52301, 14201 },
    { 14201, 57005 },
    { 24818, 10706 },
    { 10706, 40269 },
    { 40269, 28252 },
    { 28252, 57005 },
    { 0, 2108 },
    { 2108, 14284 },
    { 14284, 52301 },
    { 0, 58271 },
    { 58271, 63931 },
    { 63931, 14201 },
}

local skeletonColor = { r = 255, g = 0, b = 0, a = 255 }

local function drawPedSkeleton(ped)
    for _, bones in ipairs(skeletonBones) do
        local startCoords = GetWorldPositionOfEntityBone(ped, bones[1])
        local endCoords = GetWorldPositionOfEntityBone(ped, bones[2])

        if startCoords and endCoords then
            DrawLine(
                startCoords.x, startCoords.y, startCoords.z,
                endCoords.x, endCoords.y, endCoords.z,
                skeletonColor.r, skeletonColor.g, skeletonColor.b, skeletonColor.a
            )
        end
    end
end

local function transformModelPoint(position, forward, right, up, x, y, z)
    return {
        x = position.x + forward.x * y + right.x * x + up.x * z,
        y = position.y + forward.y * y + right.y * x + up.y * z,
        z = position.z + forward.z * y + right.z * x + up.z * z,
    }
end

local function drawLineBetween(a, b, color)
    DrawLine(a.x, a.y, a.z, b.x, b.y, b.z, color.r, color.g, color.b, color.a)
end

local function drawEntityBox(entity, color)
    local model = GetEntityModel(entity)
    local min, max = GetModelDimensions(model)
    local forward, right, up, position = GetEntityMatrix(entity)

    local corners = {
        transformModelPoint(position, forward, right, up, min.x, min.y, min.z),
        transformModelPoint(position, forward, right, up, max.x, min.y, min.z),
        transformModelPoint(position, forward, right, up, max.x, max.y, min.z),
        transformModelPoint(position, forward, right, up, min.x, max.y, min.z),
        transformModelPoint(position, forward, right, up, min.x, min.y, max.z),
        transformModelPoint(position, forward, right, up, max.x, min.y, max.z),
        transformModelPoint(position, forward, right, up, max.x, max.y, max.z),
        transformModelPoint(position, forward, right, up, min.x, max.y, max.z),
    }

    drawLineBetween(corners[1], corners[2], color)
    drawLineBetween(corners[2], corners[3], color)
    drawLineBetween(corners[3], corners[4], color)
    drawLineBetween(corners[4], corners[1], color)
    drawLineBetween(corners[5], corners[6], color)
    drawLineBetween(corners[6], corners[7], color)
    drawLineBetween(corners[7], corners[8], color)
    drawLineBetween(corners[8], corners[5], color)
    drawLineBetween(corners[1], corners[5], color)
    drawLineBetween(corners[2], corners[6], color)
    drawLineBetween(corners[3], corners[7], color)
    drawLineBetween(corners[4], corners[8], color)
end

local function getEntityType(entity)
    if IsEntityAPed(entity) then
        return "ped"
    end

    if IsEntityAVehicle(entity) then
        return "vehicle"
    end

    if IsEntityAnObject(entity) then
        return "object"
    end

    return "unknown"
end

local function getEntityNetworkId(entity)
    if NetworkGetEntityIsNetworked(entity) then
        return NetworkGetNetworkIdFromEntity(entity) or 0
    end

    return 0
end

local function getEntityMaxHealth(entity)
    if IsEntityAPed(entity) then
        return GetPedMaxHealth(entity) or 0
    end

    if IsEntityAVehicle(entity) then
        return GetVehicleBodyHealth(entity) or 0
    end

    return 0
end

local function getEntityArmour(entity)
    if IsEntityAPed(entity) then
        return GetPedArmour(entity) or 0
    end

    return 0
end

local function getRelationshipGroupHash(entity)
    if IsEntityAPed(entity) then
        return GetPedRelationshipGroupHash(entity) or GetPedRelationshipGroupDefaultHash(entity) or 0
    end

    return 0
end

local function getRelationshipToPlayer(entity)
    if IsEntityAPed(entity) then
        return getRelationshipLabel(GetRelationshipBetweenPeds(entity, PlayerPedId()))
    end

    return ""
end

local function sendEntityInfo(entity)
    local coords = GetEntityCoords(entity)
    local heading = GetEntityHeading(entity)
    local playerCoords = GetEntityCoords(PlayerPedId())
    local entityCoords = GetEntityCoords(entity)

    FetchNui("inspectEntity", {
        entityType = getEntityType(entity),
        entityId = entity,
        entityNetId = getEntityNetworkId(entity),
        entityCoords = roundVector4(vector4(coords.x, coords.y, coords.z, heading), 2),
        entityRotation = roundVector3(GetEntityRotation(entity), 2),
        entityVelocity = roundVector3(GetEntityVelocity(entity), 2),
        modelId = GetEntityModel(entity),
        modelName = GetEntityArchetypeName(entity),
        entityOwner = GetPlayerServerId(NetworkGetEntityOwner(entity)),
        distanceToEntity = round(#(playerCoords - entityCoords), 2),
        entityHealth = GetEntityHealth(entity),
        entityMaxHealth = getEntityMaxHealth(entity),
        entityArmour = getEntityArmour(entity),
        entityRelationshipGroupHash = getRelationshipGroupHash(entity),
        entityRelationshipToPlayer = getRelationshipToPlayer(entity),
    })
end

function StartEntityInspector()
    local infoInterval = Zyra.setInterval(function()
        if inspectedEntity then
            sendEntityInfo(inspectedEntity)
        end
    end, 50)

    local renderInterval = Zyra.setInterval(function()
        local playerPed = PlayerPedId()
        local white = { r = 255, g = 255, b = 255, a = 200 }
        local playerCoords = GetEntityCoords(playerPed)
        local hit, hitCoords, entity = raycastCamera(1000.0)

        if not hit then
            inspectedEntity = nil
            return
        end

        if not IsEntityAVehicle(entity) and not IsEntityAPed(entity) and not IsEntityAnObject(entity) then
            return
        end

        inspectedEntity = entity
        drawEntityBox(entity, { r = 0, g = 255, b = 0, a = 200 })

        if IsEntityAPed(entity) then
            drawPedSkeleton(entity)
        end

        if IsControlJustReleased(0, 47) then
            frozenEntities[entity] = not frozenEntities[entity]
            FreezeEntityPosition(entity, frozenEntities[entity])
        end

        if IsControlJustReleased(0, 38) then
            SetEntityAsMissionEntity(entity, true, true)

            if IsEntityAVehicle(entity) then
                DeleteVehicle(entity)
            else
                DeleteEntity(entity)
            end
        end

        DrawLine(
            playerCoords.x, playerCoords.y, playerCoords.z,
            hitCoords.x, hitCoords.y, hitCoords.z,
            white.r, white.g, white.b, white.a
        )
    end, 0, function()
        Zyra.clearInterval(infoInterval)
        inspectedEntity = nil
    end)

    return renderInterval
end
