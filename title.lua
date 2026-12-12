
-- Battle Chess title screen for CC:Tweaked
-- Designed for a 3x3 Advanced Monitor at text scale 0.5.

local image = dofile("image_data.lua")
local dfpwm = require("cc.audio.dfpwm")
local monitor = peripheral.find("monitor")
local speaker = peripheral.find("speaker")

local oldTerm = term.current()
local display = monitor or oldTerm

if monitor then
    monitor.setTextScale(0.5)
end

local w, h = display.getSize()
display.setBackgroundColor(colors.black)
display.setTextColor(colors.white)
display.clear()

local function drawImage()
    w, h = display.getSize()

    if w < image.width or h < image.height then
        display.setCursorPos(1, math.max(1, math.floor(h / 2) - 1))
        display.write("BATTLE CHESS")
        display.setCursorPos(1, math.max(1, math.floor(h / 2)))
        display.write("Needs 48x27 display")
        return
    end

    local x = math.floor((w - image.width) / 2) + 1
    local y = math.floor((h - image.height) / 2) + 1

    for row = 1, image.height do
        display.setCursorPos(x, y + row - 1)

        local chars = tostring(image.chars[row] or "")
        local fg = tostring(image.fg[row] or "")
        local bg = tostring(image.bg[row] or "")

        -- Trim oversized rows
        chars = chars:sub(1, image.width)
        fg = fg:sub(1, image.width)
        bg = bg:sub(1, image.width)

        -- Pad undersized rows
        chars = chars .. string.rep(" ", image.width - #chars)
        fg = fg .. string.rep("f", image.width - #fg)
        bg = bg .. string.rep("0", image.width - #bg)

        display.blit(chars, fg, bg)
    end
end

local running = true

local function musicLoop()
    if not speaker then
        return
    end

    while running do
        local decoder = dfpwm.make_decoder()

        for chunk in io.lines("music.dfpwm", 16 * 1024) do
            if not running then
                break
            end

            local buffer = decoder(chunk)

            while running and not speaker.playAudio(buffer) do
                os.pullEvent("speaker_audio_empty")
            end
        end
    end
end

local function waitForStart()
    while true do
        local _, key = os.pullEvent("key")

        if key == keys.enter or key == keys.space then
            running = false
            break
        end
    end
end

drawImage()

if speaker then
    parallel.waitForAll(waitForStart, musicLoop)
else
    waitForStart()
end

if speaker then
    speaker.stop()
end

display.setBackgroundColor(colors.black)
display.setTextColor(colors.white)
display.clear()
display.setCursorPos(1, 1)

term.redirect(oldTerm)
print("Battle Chess title screen closed.")
-- Battle Chess title screen for CC:Tweaked
-- Designed for a 3x3 Advanced Monitor at text scale 0.5.
local image = dofile("image_data.lua")
local dfpwm = require("cc.audio.dfpwm")
local monitor = peripheral.find("monitor")
local speaker = peripheral.find("speaker")

local oldTerm = term.current()
local display = monitor or oldTerm
if monitor then monitor.setTextScale(0.5) end

local w, h = display.getSize()
display.setBackgroundColor(colors.black)
display.setTextColor(colors.white)
display.clear()

local function drawImage()
  w, h = display.getSize()
  if w < image.width or h < image.height then
    display.setCursorPos(1, math.max(1, math.floor(h / 2) - 1))
    display.write("BATTLE CHESS")
    display.setCursorPos(1, math.max(1, math.floor(h / 2)))
    display.write("Needs 48x27 display")
    return
  end
  local x = math.floor((w - image.width) / 2) + 1
  local y = math.floor((h - image.height) / 2) + 1
 for row = 1, image.height do
  display.setCursorPos(x, y + row - 1)

  local chars = tostring(image.chars[row] or "")
  local fg = tostring(image.fg[row] or "")
  local bg = tostring(image.bg[row] or "")

  -- Make all three strings exactly image.width characters
  chars = chars:sub(1, image.width)
  fg = fg:sub(1, image.width)
  bg = bg:sub(1, image.width)

  if #chars < image.width then
    chars = chars .. string.rep(" ", image.width - #chars)
  end

  if #fg < image.width then
    fg = fg .. string.rep("f", image.width - #fg)
  end

  if #bg < image.width then
    bg = bg .. string.rep("0", image.width - #bg)
  end

  display.blit(chars, fg, bg)
end
end

local running = true
local function musicLoop()
  if not speaker then return end
  while running do
    local decoder = dfpwm.make_decoder()
    for chunk in io.lines("music.dfpwm", 16 * 1024) do
      if not running then break end
      local buffer = decoder(chunk)
      while running and not speaker.playAudio(buffer) do
        os.pullEvent("speaker_audio_empty")
      end
    end
  end
end

local function waitForStart()
  while true do
    local _, key = os.pullEvent("key")
    if key == keys.enter or key == keys.space then
      running = false
      break
    end
  end
end

drawImage()
if speaker then
  parallel.waitForAll(waitForStart, musicLoop)
else
  waitForStart()
end

if speaker then speaker.stop() end
display.setBackgroundColor(colors.black)
display.setTextColor(colors.white)
display.clear()
display.setCursorPos(1, 1)
term.redirect(oldTerm)
print("Battle Chess title screen closed.")
