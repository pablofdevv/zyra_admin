function OnStaffDutyToggled(callback)
  AddStateBagChangeHandler("zyra_admin_staff_duty", nil, function(bagName, key, value)
    local player = GetPlayerFromStateBagName(bagName)

    if player == Zyra.cache.playerId then
      callback(value)
    end
  end)
end