Zyra.registerNuiServer("signaling:to:host")
Zyra.registerNuiServer("signaling:to:viewer")
Zyra.registerNuiServer("signaling:session:close")

Zyra.registerNetEvent("signaling:from:viewer", function(payload)
  FetchNui("signaling:from:viewer", payload)
end)

Zyra.registerNetEvent("signaling:from:host", function(payload)
  FetchNui("signaling:from:host", payload)
end)

Zyra.registerNetEvent("signaling:session:ended", function(payload)
  FetchNui("signaling:session:ended", payload)
end)