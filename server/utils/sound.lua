local soundBaseUrl = ("https://cfx-nui-%s/web/sfx/"):format(GetCurrentResourceName())

Sound = {}

function Sound.player(playerSource, soundName, volume, looped, options)
end

exports("sound:player", function(...)
  return Sound.player(...)
end)