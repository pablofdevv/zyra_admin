UserConfig = {
  show_names_ranges = 50,
  tag_format = "{group} [{svid}] {name}",
  staff_tag_format = "{group} [{svid}] {name}",
  _staff_tag_locked = false,
  _staff_tag_format = nil
}

RegisterNuiCallback("updateGameConfig", function(data, callback)
  for key, value in pairs(data) do
    UserConfig[key] = value
  end

  TriggerEvent("zyra_admin:refreshGamerTags")
  callback(true)
end)

Zyra.registerNetEvent("staff:tagFormatUpdate", function(data)
  if not data then
    return
  end

  UserConfig._staff_tag_locked = data.locked
  UserConfig._staff_tag_format = data.format

  TriggerEvent("zyra_admin:refreshGamerTags")
  FetchNui("staff:tagFormatUpdate", data)
end)