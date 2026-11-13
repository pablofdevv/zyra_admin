local runtimeDictionaryName = "zyra_admin_dict"
local runtimeDictionary = CreateRuntimeTxd(runtimeDictionaryName)
local spriteVersions = {}
local spriteTextures = {}
local visibleSprites = {}

local function getTextureName(group)
  return "staff_sprite_" .. group .. "_" .. (spriteVersions[group] or 0)
end

local function updateSpriteTexture(group, base64)
  if not base64 or base64 == "" then
    spriteTextures[group] = nil
    return
  end

  spriteVersions[group] = (spriteVersions[group] or 0) + 1

  local texture = CreateRuntimeTextureFromImage(runtimeDictionary, getTextureName(group), base64)
  local attempts = 0

  while texture == 0 and attempts < 50 do
    Wait(100)
    attempts = attempts + 1
  end

  if texture == 0 then
    print(("[zyra_admin] Failed to create sprite texture for group '%s' after 5s"):format(group))
    spriteTextures[group] = nil
    return
  end

  local width = GetRuntimeTextureWidth(texture)
  local height = GetRuntimeTextureHeight(texture)

  spriteTextures[group] = {
    handle = texture,
    base64 = base64,
    aspectRatio = width / height
  }
end

local function updatePlayerSprite(serverId, stateOverride)
  if not serverId then
    return
  end

  stateOverride = stateOverride or {}

  local state = Player(serverId).state
  local group = stateOverride.staff_group
  if group == nil then
    group = state.zyra_admin_staff_group
  end

  if not group then
    visibleSprites[serverId] = nil
    return
  end

  local onDuty = stateOverride.duty
  if onDuty == nil then
    onDuty = state.zyra_admin_staff_duty
  end

  if not onDuty then
    visibleSprites[serverId] = nil
    return
  end

  local showSprite = stateOverride.show_sprite
  if showSprite == nil then
    showSprite = state.zyra_admin_show_sprite
  end

  if not showSprite then
    visibleSprites[serverId] = nil
    return
  end

  local spriteConfig = GlobalState.zyra_admin_staff_sprites and GlobalState.zyra_admin_staff_sprites[group]
  if not spriteConfig or not spriteConfig.enabled then
    visibleSprites[serverId] = nil
    return
  end

  visibleSprites[serverId] = {
    group = group,
    size = spriteConfig.size
  }
end

local function refreshPlayerSprites()
  local serverIds = {}

  for serverId in pairs(visibleSprites) do
    serverIds[serverId] = true
  end

  for _, player in ipairs(GetActivePlayers()) do
    serverIds[GetPlayerServerId(player)] = true
  end

  for serverId in pairs(serverIds) do
    updatePlayerSprite(serverId)
  end
end

local function getSpriteHeightOffset(size)
  return 1 + (size * 0.5)
end

local function drawStaffSprites()
  if next(visibleSprites) == nil then
    Wait(500)
    return
  end

  local drewSprite = false

  for serverId, sprite in pairs(visibleSprites) do
    local texture = spriteTextures[sprite.group]
    if texture then
      local player = GetPlayerFromServerId(serverId)
      if player ~= -1 then
        local ped = GetPlayerPed(player)
        if ped ~= 0 and DoesEntityExist(ped) then
          local coords = GetEntityCoords(ped)
          local size = sprite.size

          DrawMarker(
            9,
            coords.x,
            coords.y,
            coords.z + getSpriteHeightOffset(size),
            0.0,
            0.0,
            0.0,
            0.0,
            90.0,
            90.0,
            size,
            size,
            size,
            255,
            255,
            255,
            255,
            false,
            false,
            2,
            true,
            runtimeDictionaryName,
            getTextureName(sprite.group),
            false
          )

          drewSprite = true
        end
      end
    end
  end

  if not drewSprite then
    Wait(500)
  end
end

Zyra.registerNetEvent("sprite:update", function(group, base64)
  updateSpriteTexture(group, base64)
end)

AddEventHandler("onClientResourceStart", function(resourceName)
  if resourceName ~= GetCurrentResourceName() then
    return
  end

  local function serverIdFromBag(bagName)
    local player = GetPlayerFromStateBagName(bagName)
    if not player or player < 0 then
      return nil
    end

    return GetPlayerServerId(player)
  end

  AddStateBagChangeHandler("zyra_admin_staff_group", nil, function(bagName, key, value)
    local serverId = serverIdFromBag(bagName)
    if serverId then
      updatePlayerSprite(serverId, { staff_group = value or false })
    end
  end)

  AddStateBagChangeHandler("zyra_admin_staff_duty", nil, function(bagName, key, value)
    local serverId = serverIdFromBag(bagName)
    if serverId then
      updatePlayerSprite(serverId, { duty = value and true or false })
    end
  end)

  AddStateBagChangeHandler("zyra_admin_show_sprite", nil, function(bagName, key, value)
    local serverId = serverIdFromBag(bagName)
    if serverId then
      updatePlayerSprite(serverId, { show_sprite = value and true or false })
    end
  end)

  AddStateBagChangeHandler("zyra_admin_staff_sprites", "global", function()
    refreshPlayerSprites()
  end)

  refreshPlayerSprites()
  Zyra.setInterval(drawStaffSprites)

  for group, sprite in pairs(GlobalState.zyra_admin_staff_sprites or {}) do
    if sprite.base64 ~= "" then
      updateSpriteTexture(group, sprite.base64)
    end
  end
end)