local maleFreemodeModel = joaat("mp_m_freemode_01")
local femaleFreemodeModel = joaat("mp_f_freemode_01")
local savedOutfit = nil

RegisterNuiCallback("clothingmenu:equip", function(data, callback)
  savedOutfit = SaveCurrentOutfit()
  LoadStaffClothing(data)
  callback(true)
end)

RegisterNuiCallback("clothingmenu:restore", function(data, callback)
  if savedOutfit then
    LoadStaffClothing(savedOutfit)
    callback(true)
    return
  end

  callback(false)
end)

Zyra.registerNetEvent("clothing:staff:equip", function(data)
  if type(data) == "table" then
    LoadStaffClothing(data)
  end
end)

Zyra.registerNetEvent("clothing:staff:remove", function()
  Zyra.clothing.loadPlayerSkin()
end)

RegisterNuiCallback("clothingmenu:clone", function(data, callback)
  local gender = data and data.gender
  local ped = PlayerPedId()
  local targetModel = nil
  local previousOutfit = nil

  if gender == "male" then
    targetModel = maleFreemodeModel
  elseif gender == "female" then
    targetModel = femaleFreemodeModel
  end

  if targetModel and GetEntityModel(ped) ~= targetModel then
    previousOutfit = SaveCurrentOutfit()
    LoadPedGender(gender)
    Wait(50)
    ped = PlayerPedId()
  end

  local outfit = SaveCurrentOutfit()

  if previousOutfit then
    LoadStaffClothing(previousOutfit)
  end

  callback(outfit)
end)

function LoadPedGender(gender)
  local model

  if gender == "male" then
    model = maleFreemodeModel
  elseif gender == "female" then
    model = femaleFreemodeModel
  else
    return
  end

  Zyra.requestModel(model)
  SetPlayerModel(PlayerId(), model)
  SetPedDefaultComponentVariation(PlayerPedId())
  SetModelAsNoLongerNeeded(model)
end

function SaveCurrentOutfit()
  local ped = PlayerPedId()
  local outfit = {
    model = GetEntityModel(ped),
    props = {},
    accessories = {},
    helmet = {
      index = GetPedHelmetStoredHatPropIndex(ped),
      texture = GetPedHelmetStoredHatTexIndex(ped),
      enabled = IsPedWearingHelmet(ped)
    }
  }

  for _, componentId in ipairs({ 1, 3, 4, 5, 6, 7, 8, 9, 10, 11 }) do
    outfit.props[#outfit.props + 1] = {
      propId = componentId,
      drawable = GetPedDrawableVariation(ped, componentId),
      texture = GetPedTextureVariation(ped, componentId)
    }
  end

  for _, componentId in ipairs({ 0, 1, 2, 6, 7 }) do
    local drawableId = GetPedPropIndex(ped, componentId)
    local textureId = GetPedPropTextureIndex(ped, componentId)

    if drawableId < 0 then
      textureId = 0
    else
      textureId = math.max(0, textureId)
    end

    outfit.accessories[#outfit.accessories + 1] = {
      componentID = componentId,
      drawableId = drawableId,
      textureId = textureId,
      attach = true
    }
  end

  return outfit
end

function LoadStaffClothing(outfit)
  local ped = PlayerPedId()

  ClearAllPedProps(ped)
  RemovePedHelmet(ped, true)

  if GetEntityModel(PlayerPedId()) ~= outfit.model then
    local model = Zyra.requestModel(outfit.model)
    SetPlayerModel(PlayerId(), model)
    ped = PlayerPedId()
    SetPedDefaultComponentVariation(ped)
    SetModelAsNoLongerNeeded(model)
  end

  for _, component in ipairs(outfit.props) do
    if IsPedComponentVariationValid(ped, component.propId, component.drawable, component.texture) then
      SetPedComponentVariation(ped, component.propId, component.drawable, component.texture, 0)
    end
  end

  Wait(0)

  for _, accessory in ipairs(outfit.accessories) do
    if accessory.drawableId >= 0 then
      local attach = accessory.attach
      if attach == nil then
        attach = true
      end

      local textureId = accessory.textureId
      if textureId == nil or textureId < 0 then
        textureId = 0
      end

      SetPedPropIndex(ped, accessory.componentID, accessory.drawableId, textureId, attach)
    end
  end
end