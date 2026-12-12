-- BATTLE CHESS - GitHub network launcher for CC:Tweaked
-- Only this small launcher needs to be stored on the computer.
-- Game code and graphics are loaded into memory; DFPWM music is streamed.

local BASE = "https://raw.githubusercontent.com/BigSousa/Battle-Chess/main/"

local function fetch(path, binary)
  local url = BASE .. path
  local response, err = http.get(url, nil, binary == true)
  if not response then
    error("Could not download " .. path .. ": " .. tostring(err), 0)
  end
  local ok, data = pcall(function() return response.readAll() end)
  pcall(function() response.close() end)
  if not ok then error("Could not read " .. path .. ": " .. tostring(data), 0) end
  if not data or #data == 0 then error("Downloaded file is empty: " .. path, 0) end
  return data
end

local function loadRemote(path)
  local source = fetch(path, false)
  local chunk, err = load(source, "@github/" .. path, "t", _ENV)
  if not chunk then error("Lua error in " .. path .. ": " .. tostring(err), 0) end
  return chunk()
end

local oldDofile = dofile
local oldLines = io.lines
local oldExists = fs.exists

-- title.lua uses dofile("image_data.lua"). Load that module directly from GitHub.
dofile = function(path)
  if path == "image_data.lua" then
    return loadRemote("image_data.lua")
  end
  return oldDofile(path)
end

-- Both title.lua and game.lua read music with io.lines(). Stream each chunk
-- from an HTTP response instead of creating music.dfpwm on the computer.
io.lines = function(path, ...)
  if path ~= "music.dfpwm" then return oldLines(path, ...) end

  local response, err = http.get(BASE .. "music.dfpwm", nil, true)
  if not response then error("Could not stream music: " .. tostring(err), 0) end
  local chunkSize = select(1, ...) or (16 * 1024)
  local closed = false
  local function closeResponse()
    if not closed then
      closed = true
      pcall(function() response.close() end)
    end
  end
  return function()
    if closed then return nil end
    local chunk = response.read(chunkSize)
    if not chunk or #chunk == 0 then
      closeResponse()
      return nil
    end
    return chunk
  end
end

-- The existing game checks for the local music file before enabling playback.
fs.exists = function(path)
  if path == "music.dfpwm" then return true end
  return oldExists(path)
end

local ok, err = pcall(function()
  loadRemote("title.lua")
  loadRemote("game.lua")
end)

-- Restore normal APIs after the game exits.
dofile = oldDofile
io.lines = oldLines
fs.exists = oldExists

if not ok then
  term.redirect(term.native())
  term.setBackgroundColor(colors.black)
  term.setTextColor(colors.red)
  term.clear()
  term.setCursorPos(1, 1)
  print("BATTLE CHESS - NETWORK ERROR")
  print(tostring(err))
  print("Check the GitHub repository and HTTP access.")
end
