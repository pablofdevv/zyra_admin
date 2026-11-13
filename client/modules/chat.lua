Zyra.registerNuiServerCallback("chat:sendMessage")
Zyra.registerNuiServerCallback("chat:player:createReport")
Zyra.registerNuiServerCallback("chat:player:closeReport", nil, function(shouldClearFocus)
  if shouldClearFocus then
    SetNuiFocus(false, false)
  end
end)
Zyra.registerNuiServerCallback("chat:staff:closeReport")
Zyra.registerNuiServerCallback("chat:player:fetchReport")
Zyra.registerNuiServerCallback("chat:staff:deleteChat")
Zyra.registerNuiServerCallback("chat:staff:updateName")

Zyra.listenForServerNuiEvent("chat:deleted")
Zyra.listenForServerNuiEvent("chat:updated")
Zyra.listenForServerNuiEvent("chat:new")

Zyra.registerNuiServerCallback("chat:staff:fetchAll")
Zyra.registerNuiServerCallback("chat:staff:createChat")
Zyra.registerNuiServerCallback("chat:join")

Zyra.registerNuiServer("chat:leave")
Zyra.registerNuiServer("chat:joinCall")
Zyra.registerNuiServer("chat:leaveCall")

Zyra.registerNuiServerCallback("chat:staff:claimReport")
Zyra.registerNuiServerCallback("chat:staff:unclaimReport")

Zyra.listenForServerNuiEvent("notify:toast")
Zyra.listenForServerNuiEvent("chat:notify")
Zyra.listenForServerNuiEvent("chat:receiveMessage")
Zyra.listenForServerNuiEvent("chat:closed")