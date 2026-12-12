-- Battle Chess title screen for CC:Tweaked
-- Full-color half-block image renderer (▀): 2 vertical pixels per terminal cell.

local keyboard = peripheral.find("tm_keyboard")
if keyboard then keyboard.setFireNativeEvents(true) end

local image = dofile("image_data.lua")
local dfpwm = require("cc.audio.dfpwm")
local monitor = peripheral.find("monitor")
local speaker = peripheral.find("speaker")
local oldTerm = term.current()
local display = monitor or oldTerm

if monitor then monitor.setTextScale(0.5) end

local running = true
local function drawImage()
    local w, h = display.getSize()
    local imageRows = math.floor(image.height / 2)

    display.setBackgroundColor(colors.black)
    display.setTextColor(colors.white)
    display.clear()

    if w < image.width or h < imageRows then
        display.setCursorPos(1, math.max(1, math.floor(h / 2) - 1))
        display.write("BATTLE CHESS")
        display.setCursorPos(1, math.max(1, math.floor(h / 2)))
        display.write("Needs 57x38 display")
        return
    end

    local x = math.floor((w - image.width) / 2) + 1
    local y = math.floor((h - imageRows) / 2) + 1
    for row = 1, imageRows do
        local fg = tostring(image.top[row] or "")
        local bg = tostring(image.bottom[row] or "")
        display.setCursorPos(x, y + row - 1)
        for col = 1, image.width do
            local topColor = fg:sub(col, col)
            local bottomColor = bg:sub(col, col)
            display.setTextColor(colors.fromBlit(topColor ~= "" and topColor or "f"))
            display.setBackgroundColor(colors.fromBlit(bottomColor ~= "" and bottomColor or "f"))
            display.write("▀")
        end
    end
end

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

drawImage()
if speaker then
    parallel.waitForAny(function()
        while running do
            os.pullEvent("key")
            running = false
        end
    end, musicLoop)
else
    os.pullEvent("key")
    running = false
end

if speaker then speaker.stop() end
display.setBackgroundColor(colors.black)
display.setTextColor(colors.white)
display.clear()
display.setCursorPos(1, 1)
term.redirect(oldTerm)
print("Battle Chess title screen closed.")
