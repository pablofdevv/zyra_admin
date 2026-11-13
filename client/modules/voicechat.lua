local voiceBridge = Zyra.require("bridge.client.voice")

local voiceChat = {
  isActive = false,
  channel = 0,
  chatId = 0
}

function voiceChat:set(channel, chatId)
  self.isActive = true
  self.channel = channel

  LocalPlayer.state:set("zyra_admin:callChannel", channel, true)
  voiceBridge.leaveCall()
  voiceBridge.joinCall(channel)

  self.chatId = chatId
end

function voiceChat:remove()
  self.isActive = false
  self.channel = 0

  LocalPlayer.state:set("zyra_admin:callChannel", 0, true)
  voiceBridge.leaveCall()
end

Zyra.registerNuiServerCallback("chat:joinVoice")
Zyra.registerNuiServer("chat:leaveVoice")

Zyra.registerNetEventStrict("voicechat:join", function(channel, chatId)
  voiceChat:set(channel, chatId)
end)

Zyra.registerNetEventStrict("voicechat:leave", function()
  voiceChat:remove()
end)

RegisterNuiCallback("voicechat:isInCall", function(chatId, callback)
  callback(voiceChat.chatId == chatId and voiceChat.chatId)
end)

onResourceStop(function()
  if voiceChat.isActive then
    voiceBridge.leaveCall()
  end
end)