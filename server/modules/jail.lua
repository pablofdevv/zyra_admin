if not Config.jail then
  Zyra.print.error([[
JAIL CONFIG NOT FOUND
Check latest the config.json and update your config.json]])
end

if not Config.jail.enabled then
  return
end

local activeSentences = {}
local jailCells = {}
local PLAYTIME_PERSIST_INTERVAL = 15000
local ACTIVE_SENTENCE_WHERE = "((COALESCE(time_mode, 'date') = 'date' AND expires_at > UTC_TIMESTAMP()) OR (time_mode = 'playtime' AND remaining_ms > 0))"
local SELECT_SENTENCE = "SELECT *, TIMESTAMPDIFF(SECOND, '1970-01-01 00:00:00', expires_at) as expires_at, TIMESTAMPDIFF(SECOND, '1970-01-01 00:00:00', created_at) as created_at"

local function nowMs()
  return os.time() * 1000
end

for _, cell in ipairs(Config.jail.jail_cells) do
  jailCells[cell.name] = {
    coords = cell.coords,
    safeRadius = cell.safeRadius,
    inmates = {},
    name = cell.name
  }
end

local function getRandomCell()
  local cells = {}

  for _, cell in pairs(jailCells) do
    cells[#cells + 1] = cell
  end

  if #cells == 0 then
    return nil
  end

  return cells[math.random(1, #cells)]
end

local function normalizeTimeMode(timeMode)
  return timeMode == "playtime" and "playtime" or "date"
end

local function hydrateSentence(sentence)
  sentence.time_mode = normalizeTimeMode(sentence.time_mode)
  sentence.expires_at = tonumber(sentence.expires_at) or 0
  sentence.created_at = tonumber(sentence.created_at) or 0
  sentence.bucket = tonumber(sentence.bucket) or 0
  sentence.duration_ms = tonumber(sentence.duration_ms) or math.max(0, (sentence.expires_at - sentence.created_at) * 1000)
  sentence.remaining_ms = math.max(0, tonumber(sentence.remaining_ms) or 0)
  return sentence
end

local function removePlayerFromCells(playerSource)
  for _, cell in pairs(jailCells) do
    if cell.inmates[playerSource] then
      cell.inmates[playerSource] = nil
      break
    end
  end
end

local function tickPlaytime(sentence)
  if not sentence or sentence.time_mode ~= "playtime" then
    return false
  end

  local currentTime = nowMs()
  local lastPlaytime = sentence.last_playtime_at or currentTime
  local elapsed = math.max(0, currentTime - lastPlaytime)

  sentence.last_playtime_at = currentTime

  if elapsed <= 0 then
    return false
  end

  sentence.remaining_ms = math.max(0, (tonumber(sentence.remaining_ms) or 0) - elapsed)
  return true
end

local function persistPlaytime(sentence, completed)
  if not sentence or sentence.time_mode ~= "playtime" or not sentence.id then
    return
  end

  if completed then
    sentence.remaining_ms = 0
    MySQL.update.await("UPDATE zyra_admin_jail SET remaining_ms = 0, expires_at = UTC_TIMESTAMP() WHERE id = ?", { sentence.id })
    return
  end

  MySQL.update.await("UPDATE zyra_admin_jail SET remaining_ms = ? WHERE id = ?", {
    math.floor(sentence.remaining_ms or 0),
    sentence.id
  })
end

local function cleanupPlayer(playerSource)
  local sentence = activeSentences[playerSource]
  if sentence then
    tickPlaytime(sentence)
    persistPlaytime(sentence, sentence.time_mode == "playtime")
  end

  activeSentences[playerSource] = nil
  removePlayerFromCells(playerSource)
end

local function processJailSentence(playerSource, charId, sentence)
  sentence = sentence or MySQL.prepare.await(
    SELECT_SENTENCE .. " FROM zyra_admin_jail WHERE char_id = ? AND " .. ACTIVE_SENTENCE_WHERE .. " ORDER BY id DESC LIMIT 1",
    { charId }
  )

  if not sentence then
    return
  end

  sentence = hydrateSentence(sentence)

  if sentence.time_mode == "playtime" and sentence.remaining_ms <= 0 then
    return
  end

  if type(sentence.last_coords) == "string" then
    sentence.last_coords = json.decode(sentence.last_coords)
  end

  local cell
  if sentence.cell_name and jailCells[sentence.cell_name] then
    cell = jailCells[sentence.cell_name]
  else
    cell = getRandomCell()
    if not cell then
      return
    end
  end

  removePlayerFromCells(playerSource)
  SetPlayerRoutingBucket(tostring(playerSource), sentence.bucket)

  local activeSentence = {
    id = sentence.id,
    char_id = charId,
    time_mode = sentence.time_mode,
    expires_at = sentence.expires_at,
    duration_ms = sentence.duration_ms,
    remaining_ms = sentence.remaining_ms,
    last_coords = sentence.last_coords,
    bucket = sentence.bucket,
    last_playtime_at = nowMs(),
    last_persist_at = nowMs()
  }

  activeSentences[playerSource] = activeSentence
  cell.inmates[playerSource] = activeSentence

  local ped = GetPlayerPed(playerSource)
  RequestAnticheatBypass(playerSource, 5)
  SetEntityCoords(ped, cell.coords.x, cell.coords.y, cell.coords.z, false, false, false, false)
  SetEntityHeading(ped, cell.coords.w)

  Zyra.triggerClientEvent("trigger_command", playerSource, Config.commands.sentence.name)
end

exports("proccessJailSentence", processJailSentence)

local function playerUnjailed(playerSource, coords)
  activeSentences[playerSource] = nil
  removePlayerFromCells(playerSource)

  Zyra.notifyPlayer(playerSource, {
    title = Locales.you_are_free,
    description = Locales.your_jail_sentence_has_ended,
    type = "success"
  })

  SetTimeout(2000, function()
    if GetPlayerName(playerSource) then
      SetPlayerRoutingBucket(tostring(playerSource), 0)
      RequestAnticheatBypass(playerSource, 5)
      SetEntityCoords(GetPlayerPed(playerSource), coords.x, coords.y, coords.z, true, false, false, false)
    end
  end)
end

exports("playerUnjailed", playerUnjailed)

AddEventHandler("playerDropped", function()
  cleanupPlayer(source)
end)

onResourceStop(function()
  for playerSource in pairs(activeSentences) do
    cleanupPlayer(playerSource)
  end
end)

AddEventHandler("zyra_admin:server:playerLoaded", function(playerSource)
  local player = Zyra.player.getPlayerObject(playerSource)
  if not player then
    return
  end

  local charId = Zyra.player.getCharId(player)
  if not charId then
    return
  end

  processJailSentence(playerSource, charId)
end)

local function getPlayerCell(playerSource)
  for _, cell in pairs(jailCells) do
    if cell.inmates[playerSource] then
      return cell
    end
  end
end

local function isInsideAssignedCell(playerSource, coords)
  local cell = getPlayerCell(playerSource)
  if not cell then
    return false, nil
  end

  local distance = #(vector3(coords.x, coords.y, coords.z) - vector3(cell.coords.x, cell.coords.y, cell.coords.z))
  return distance <= cell.safeRadius, cell
end

Zyra.addEventHandler("database:loaded", function()
  CreateThread(function()
    while true do
      Wait(Config.loop_delays.jail_coordinate_check or 5000)

      for playerSource, sentence in pairs(activeSentences) do
        if not GetPlayerName(playerSource) then
          cleanupPlayer(playerSource)
        else
          local completed = false

          if sentence.time_mode == "playtime" then
            tickPlaytime(sentence)
            completed = (sentence.remaining_ms or 0) <= 0
          else
            completed = sentence.expires_at < os.time()
          end

          if completed then
            persistPlaytime(sentence, sentence.time_mode == "playtime")
            playerUnjailed(playerSource, sentence.last_coords)
          else
            local ped = GetPlayerPed(playerSource)
            if ped then
              if sentence.time_mode == "playtime" then
                local shouldPersist = not sentence.last_persist_at or nowMs() - sentence.last_persist_at >= PLAYTIME_PERSIST_INTERVAL
                if shouldPersist then
                  persistPlaytime(sentence, false)
                  sentence.last_persist_at = nowMs()
                end
              end

              local currentBucket = GetPlayerRoutingBucket(tostring(playerSource))
              if sentence.bucket ~= currentBucket then
                SetPlayerRoutingBucket(tostring(playerSource), sentence.bucket)
              end

              local coords = GetEntityCoords(ped)
              local inside, cell = isInsideAssignedCell(playerSource, coords)
              if not inside and cell then
                RequestAnticheatBypass(playerSource, 5)
                SetEntityCoords(ped, cell.coords.x, cell.coords.y, cell.coords.z, false, false, false, false)
                SetEntityHeading(ped, cell.coords.w)
              end
            else
              cleanupPlayer(playerSource)
            end
          end
        end
      end
    end
  end)

  local rows = MySQL.query.await(SELECT_SENTENCE .. " FROM zyra_admin_jail WHERE " .. ACTIVE_SENTENCE_WHERE)
  local sentencesByCharId = {}

  for _, sentence in ipairs(rows) do
    local hydrated = hydrateSentence(sentence)
    hydrated.last_coords = json.decode(sentence.last_coords)
    sentencesByCharId[sentence.char_id] = hydrated
  end

  for _, playerSourceText in ipairs(GetPlayers()) do
    local playerSource = tonumber(playerSourceText)
    local player = Zyra.player.getPlayerObject(playerSource)

    if player then
      local charId = Zyra.player.getCharId(player)
      local sentence = sentencesByCharId[charId]

      if sentence then
        processJailSentence(playerSource, charId, sentence)
      end
    end
  end
end)