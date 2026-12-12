
-- Battle Chess title screen for CC:Tweaked
-- Fixed ASCII-safe image renderer

local keyboard = peripheral.find("tm_keyboard")

if keyboard then
    keyboard.setFireNativeEvents(true)
end

local image = dofile("image_data.lua")
local dfpwm = require("cc.audio.dfpwm")

local monitor = peripheral.find("monitor")
local speaker = peripheral.find("speaker")

local oldTerm = term.current()
local display = monitor or oldTerm

if monitor then
    monitor.setTextScale(0.5)
end

local running = true

local function drawImage()
    local w, h = display.getSize()

    display.setBackgroundColor(colors.black)
    display.setTextColor(colors.white)
    display.clear()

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
        local fg = tostring(image.fg[row] or "")
        local bg = tostring(image.bg[row] or "")

        fg = fg:sub(1, image.width)
        bg = bg:sub(1, image.width)

        fg = fg .. string.rep("f", image.width - #fg)
        bg = bg .. string.rep("0", image.width - #bg)

        -- ASCII-only characters prevent UTF-8 blit errors.
        -- Use the original foreground colors as the visible image.
        local chars = string.rep(" ", image.width)
        local backgrounds = fg

        display.setCursorPos(x, y + row - 1)
        display.blit(chars, bg, backgrounds)
    end
end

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


drawImage()

if speaker then
    parallel.waitForAny(function()
        while running do
            local event, key = os.pullEvent("key")
            if event == "key" then
                running = false
            end
        end
    end, musicLoop)
else
    os.pullEvent("key")
    running = false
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
