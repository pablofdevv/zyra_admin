local COMPONENT_IDS = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
local PROP_IDS = { 0, 1, 2, 6, 7 }

local menuOpen = false
local camera = nil
local controlThread = nil
local cameraYaw = 0.0
local cameraPitch = 0.0
local cameraDistance = 2.0
local cameraHeight = 0.5
local previewHeading = 0.0
local previewPed = 0
local spawningPreviewPed = false
local currentOutfit = nil

local genderModels = {
    male = joaat("mp_m_freemode_01"),
    female = joaat("mp_f_freemode_01"),
}

local function clamp(value, min, max)
    if value < min then
        return min
    end

    if value > max then
        return max
    end

    return value
end

local function updateCamera()
    if not camera or not DoesCamExist(camera) then
        return
    end

    local targetPed = previewPed
    local coords = GetEntityCoords(targetPed)
    cameraPitch = clamp(cameraPitch, -math.pi / 3, math.pi / 3)

    local offsetX = math.sin(cameraYaw) * cameraDistance * math.cos(cameraPitch)
    local offsetY = math.cos(cameraYaw) * cameraDistance * math.cos(cameraPitch)
    local offsetZ = cameraHeight + math.sin(cameraPitch) * cameraDistance
    local cameraCoords = vector3(coords.x + offsetX, coords.y + offsetY, coords.z + offsetZ)

    SetCamCoord(camera, cameraCoords.x, cameraCoords.y, cameraCoords.z)
    PointCamAtCoord(camera, coords.x, coords.y, coords.z + cameraHeight)
end

local function destroyCamera()
    if camera and DoesCamExist(camera) then
        SetCamActive(camera, false)
        RenderScriptCams(false, true, 1000, true, true)
        DestroyCam(camera, false)
        camera = nil
    end

    controlThread = nil
end

local function createCamera()
    previewHeading = GetEntityHeading(previewPed)

    if camera and DoesCamExist(camera) then
        SetCamActive(camera, false)
        RenderScriptCams(false, true, 0, true, true)
        DestroyCam(camera, false)
        camera = nil
    end

    camera = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    if not camera or not DoesCamExist(camera) then
        print("^1[ERROR] Failed to create clothing camera^0")
        return false
    end

    cameraYaw = 0.0
    cameraPitch = 0.0
    updateCamera()
    SetCamActive(camera, true)
    RenderScriptCams(true, true, 1000, true, true)

    return true
end

local function startControlThread()
    if controlThread then
        return
    end

    controlThread = CreateThread(function()
        Wait(0)

        while menuOpen do
            Wait(0)
            SetLocalPlayerInvisibleLocally(true)

            DisableControlAction(0, 0, true)
            DisableControlAction(0, 1, true)
            DisableControlAction(0, 2, true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 30, true)
            DisableControlAction(0, 31, true)
            DisableControlAction(0, 32, true)
            DisableControlAction(0, 33, true)
            DisableControlAction(0, 34, true)
            DisableControlAction(0, 35, true)
            DisableControlAction(0, 36, true)
            DisableControlAction(0, 21, true)
            DisableControlAction(0, 22, true)

            if camera and DoesCamExist(camera) then
                updateCamera()
            end
        end

        controlThread = nil
    end)
end

local function deletePreviewPed()
    local waitCount = 0
    while spawningPreviewPed and waitCount < 50 do
        Wait(10)
        waitCount = waitCount + 1
    end

    if DoesEntityExist(previewPed) then
        DeletePed(previewPed)
        DeleteEntity(previewPed)

        waitCount = 0
        while DoesEntityExist(previewPed) and waitCount < 50 do
            Wait(10)
            waitCount = waitCount + 1
        end
    end

    previewPed = 0
    spawningPreviewPed = false
    FreezeEntityPosition(PlayerPedId(), false)
end

local spawnPreviewPed = Debounce(function(gender)
    if spawningPreviewPed then
        return
    end

    spawningPreviewPed = true

    local model = genderModels[gender]
    local coords = GetEntityCoords(PlayerPedId())
    local oldPed = previewPed
    previewPed = 0

    if DoesEntityExist(oldPed) then
        coords = GetEntityCoords(oldPed)
        DeletePed(oldPed)
        DeleteEntity(oldPed)

        local waitCount = 0
        while DoesEntityExist(oldPed) and waitCount < 50 do
            Wait(10)
            waitCount = waitCount + 1
        end
    end

    FreezeEntityPosition(PlayerPedId(), true)
    Zyra.requestModel(model)

    local ped = CreatePed(0, model, coords.x, coords.y, coords.z, 0.0, false, true)
    if not DoesEntityExist(ped) then
        spawningPreviewPed = false
        return
    end

    SetPedDefaultComponentVariation(ped)
    TaskSetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetEntityCompletelyDisableCollision(ped, true, false)
    SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z, false, false, false)

    previewPed = ped
    spawningPreviewPed = false
end, 500)

local function setMenuOpen(enabled)
    if enabled == menuOpen then
        return
    end

    menuOpen = enabled

    if enabled then
        Visibility.hideMenu()
        Visibility.hidePanel()

        if not createCamera() then
            print("^3[WARNING] Camera setup failed, menu will continue without camera^0")
        end

        SetNuiFocus(true, true)
        SetNuiFocusKeepInput(false)
        startControlThread()
    else
        currentOutfit = nil
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
        deletePreviewPed()
        destroyCamera()
    end

    FetchNui("clothing:toggle", enabled)
end

function OpenBasicClothingMenu()
    spawnPreviewPed("male")
    setMenuOpen(true)
end

function CloseBasicClothingMenu()
    setMenuOpen(false)
end

local function getPreviewComponents()
    local ped = previewPed
    if ped == 0 or not DoesEntityExist(ped) then
        return nil
    end

    local data = {
        model = GetEntityModel(ped),
        components = {},
        props = {},
    }

    for _, componentId in ipairs(COMPONENT_IDS) do
        local drawable = GetPedDrawableVariation(ped, componentId)
        local texture = GetPedTextureVariation(ped, componentId)
        local palette = GetPedPaletteVariation(ped, componentId)

        data.components[#data.components + 1] = {
            id = componentId,
            drawable = drawable,
            texture = texture,
            palette = palette,
            maxDrawable = math.max(GetNumberOfPedDrawableVariations(ped, componentId) - 1, 0),
            maxTexture = math.max(GetNumberOfPedTextureVariations(ped, componentId, drawable) - 1, 0),
            maxPalette = 15,
        }
    end

    for _, propId in ipairs(PROP_IDS) do
        local drawable = GetPedPropIndex(ped, propId)
        local texture = GetPedPropTextureIndex(ped, propId)

        if drawable < 0 then
            texture = 0
        else
            texture = math.max(0, texture)
        end

        local drawableForTexture = drawable >= 0 and drawable or 0
        data.props[#data.props + 1] = {
            id = propId,
            drawable = drawable,
            texture = texture,
            attach = drawable >= 0,
            maxDrawable = math.max(GetNumberOfPedPropDrawableVariations(ped, propId) - 1, -1),
            maxTexture = math.max(GetNumberOfPedPropTextureVariations(ped, propId, drawableForTexture) - 1, 0),
        }
    end

    return data
end

local function applyComponent(ped, component)
    local componentId = tonumber(component.id)
    if not componentId then
        return
    end

    local drawable = clamp(math.floor(tonumber(component.drawable) or 0), 0, 512)
    local texture = clamp(math.floor(tonumber(component.texture) or 0), 0, 256)
    local palette = clamp(math.floor(tonumber(component.palette) or 0), 0, 15)
    local maxDrawable = math.max(GetNumberOfPedDrawableVariations(ped, componentId) - 1, 0)

    drawable = clamp(drawable, 0, maxDrawable)
    texture = clamp(texture, 0, math.max(GetNumberOfPedTextureVariations(ped, componentId, drawable) - 1, 0))

    if IsPedComponentVariationValid(ped, componentId, drawable, texture) then
        SetPedComponentVariation(ped, componentId, drawable, texture, palette)
    end
end

local function applyProp(ped, prop)
    local propId = tonumber(prop.id)
    if not propId then
        return
    end

    local drawable = math.floor(tonumber(prop.drawable) or -1)
    local texture = math.floor(tonumber(prop.texture) or 0)
    local attach = prop.attach ~= false

    if texture < 0 then
        texture = 0
    end

    if drawable < 0 then
        ClearPedProp(ped, propId)
        return
    end

    drawable = clamp(drawable, 0, math.max(GetNumberOfPedPropDrawableVariations(ped, propId) - 1, 0))
    texture = clamp(texture, 0, math.max(GetNumberOfPedPropTextureVariations(ped, propId, drawable) - 1, 0))
    SetPedPropIndex(ped, propId, drawable, texture, attach)
end

RegisterNuiCallback("clothing:getComponents", function(_, cb)
    cb(getPreviewComponents())
end)

RegisterNuiCallback("clothing:applyComponents", function(data, cb)
    local ped = previewPed
    local success = true

    if type(data) ~= "table" then
        cb(false)
        return
    end

    for _, component in ipairs(data.components or {}) do
        if not pcall(applyComponent, ped, component) then
            success = false
        end
    end

    Wait(0)

    for _, prop in ipairs(data.props or {}) do
        if not pcall(applyProp, ped, prop) then
            success = false
        end
    end

    cb(success)
end)

RegisterNuiCallback("clothing:updateComponent", function(data, cb)
    local ped = previewPed
    local componentId = tonumber(data.componentId)
    local field = data.field
    local value = tonumber(data.value)

    if not componentId or not field or not value then
        cb(false)
        return
    end

    if componentId == -1 then
        if field == "drawable" then
            cameraRotation = value % 360
        elseif field == "texture" then
            cameraZoom = clamp(value / 100.0, 0.5, 2.0)
        end

        cb(true)
        return
    end

    local component = {
        id = componentId,
        drawable = GetPedDrawableVariation(ped, componentId),
        texture = GetPedTextureVariation(ped, componentId),
        palette = GetPedPaletteVariation(ped, componentId),
    }

    if field == "drawable" then
        component.drawable = value
    elseif field == "texture" then
        component.texture = value
    elseif field == "palette" then
        component.palette = value
    end

    cb(pcall(applyComponent, ped, component))
end)

RegisterNuiCallback("clothing:cameraRotate", function(data, cb)
    local deltaY = tonumber(data.deltaY) or 0
    cameraHeight = clamp(cameraHeight - deltaY * 0.01, -1.0, 2.0)
    cb(true)
end)

RegisterNuiCallback("clothing:cameraZoom", function(data, cb)
    local deltaX = tonumber(data.deltaX) or 0
    previewHeading = (previewHeading - deltaX * 0.5) % 360.0
    SetEntityHeading(previewPed, previewHeading)
    cb(true)
end)

RegisterNuiCallback("clothing:cameraWheelZoom", function(data, cb)
    local delta = tonumber(data.delta) or 0
    cameraDistance = clamp(cameraDistance + delta * 0.1, 0.5, 5.0)
    cb(true)
end)

RegisterNuiCallback("clothing:close", function(_, cb)
    CloseBasicClothingMenu()
    cb(true)
end)

local function loadStaffOutfit(outfit)
    local ped = previewPed
    if ped == 0 or not DoesEntityExist(ped) then
        return
    end

    ClearAllPedProps(ped)
    RemovePedHelmet(ped, true)

    if GetEntityModel(previewPed) ~= outfit.model then
        local model = Zyra.requestModel(outfit.model)
        SetPlayerModel(PlayerId(), model)
        ped = previewPed
        SetPedDefaultComponentVariation(ped)
        SetModelAsNoLongerNeeded(model)
    end

    for _, component in ipairs(outfit.props or {}) do
        if IsPedComponentVariationValid(ped, component.propId, component.drawable, component.texture) then
            SetPedComponentVariation(ped, component.propId, component.drawable, component.texture, 0)
        end
    end

    Wait(0)

    for _, accessory in ipairs(outfit.accessories or {}) do
        if accessory.drawableId >= 0 then
            local attach = accessory.attach
            if attach == nil then
                attach = true
            end

            local texture = accessory.textureId
            if texture == nil or texture < 0 then
                texture = 0
            end

            SetPedPropIndex(ped, accessory.componentID, accessory.drawableId, texture, attach)
        end
    end
end

RegisterNuiCallback("clothing:switchGender", function(data, cb)
    local gender = data and data.gender or nil
    if gender == "male" or gender == "female" then
        spawnPreviewPed(gender)
        cb(true)
    else
        cb(false)
    end
end)

RegisterNuiCallback("clothing:loadStaffOutfit", function(data, cb)
    if type(data) ~= "table" or not data.model then
        cb(false)
        return
    end

    loadStaffOutfit(data)
    cb(true)
end)

RegisterNuiCallback("clothing:open", function(_, cb)
    OpenBasicClothingMenu()
    cb(true)
end)

Zyra.registerNetEvent("zyra_admin:client:open_basic_clothing_menu", function()
    OpenBasicClothingMenu()
end)

AddEventHandler("onResourceStop", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    if menuOpen then
        CloseBasicClothingMenu()
        deletePreviewPed()
    end
end)
