-- Battle Chess launcher for CC:Tweaked
-- Run this file (or reboot with it named startup.lua).
local ok, err = pcall(function()
  shell.run("title.lua")
  shell.run("game.lua")
end)
if not ok then
  term.setBackgroundColor(colors.black)
  term.setTextColor(colors.red)
  term.clear()
  term.setCursorPos(1,1)
  print("BATTLE CHESS ERROR")
  print(tostring(err))
  print("Check that all package files are in this folder.")
end
