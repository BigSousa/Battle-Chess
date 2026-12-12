-- BATTLE CHESS - CC:Tweaked Edition
-- CC:Tweaked / Advanced Computer
-- Controls:
--   Arrow keys + Enter, mouse/touch, 1 local, 2 computer
--   R restart, S save, L load, M music, Q quit.

local oldTerm = term.current()
local function chooseDisplay()
  local mon = peripheral.find("monitor")
  if mon then
    pcall(function() mon.setTextScale(0.5) end)
    return mon, "monitor"
  end
  return oldTerm, "computer"
end

local screen, displayType = chooseDisplay()
term.redirect(screen)
local W, H = term.getSize()
local files = "abcdefgh"
local glyph = {
  K="K", Q="Q", R="R", B="B", N="N", P="P",
  k="k", q="q", r="r", b="b", n="n", p="p"
}
local WHITE, BLACK = colors.white, colors.black
local LIGHT, DARK = colors.lightGray, colors.gray
local SELECT = colors.yellow
local TARGET = colors.lime
local BORDER = colors.gray
local cellW, cellH = 4, (H >= 24 and W >= 36) and 2 or 1
local boardX = math.max(2, math.floor((W - 8 * cellW) / 2) + 1)
local boardY = 4

local function cloneBoard(b)
  local out = {}
  for r=1,8 do
    out[r] = {}
    for c=1,8 do out[r][c] = b[r][c] end
  end
  return out
end

local function initialState()
  return {
    board = {
      {"r","n","b","q","k","b","n","r"},
      {"p","p","p","p","p","p","p","p"},
      {".",".",".",".",".",".",".","."},
      {".",".",".",".",".",".",".","."},
      {".",".",".",".",".",".",".","."},
      {".",".",".",".",".",".",".","."},
      {"P","P","P","P","P","P","P","P"},
      {"R","N","B","Q","K","B","N","R"}
    },
    turn = "w",
    castle = {K=true,Q=true,k=true,q=true},
    ep = nil,
    halfmove = 0,
    fullmove = 1,
    lastMove = nil
  }
end

local function copyState(s)
  return {
    board=cloneBoard(s.board), turn=s.turn,
    castle={K=s.castle.K,Q=s.castle.Q,k=s.castle.k,q=s.castle.q},
    ep=s.ep and {s.ep[1],s.ep[2]} or nil,
    halfmove=s.halfmove, fullmove=s.fullmove,
    lastMove=s.lastMove and {s.lastMove[1],s.lastMove[2],s.lastMove[3],s.lastMove[4]} or nil
  }
end

local function colorOf(p)
  if p == "." then return nil end
  return p:match("%u") and "w" or "b"
end

local function inside(r,c)
  return r>=1 and r<=8 and c>=1 and c<=8
end

local function enemy(color)
  return color=="w" and "b" or "w"
end

local function findKing(s, color)
  local target = color=="w" and "K" or "k"
  for r=1,8 do for c=1,8 do
    if s.board[r][c] == target then return r,c end
  end end
end

local function isAttacked(s, tr, tc, byColor)
  local b = s.board
  local pawn = byColor=="w" and "P" or "p"
  local pawnRow = byColor=="w" and tr+1 or tr-1
  for dc=-1,1,2 do
    local c=tc+dc
    if inside(pawnRow,c) and b[pawnRow][c]==pawn then return true end
  end

  local knight = byColor=="w" and "N" or "n"
  local jumps={{-2,-1},{-2,1},{-1,-2},{-1,2},{1,-2},{1,2},{2,-1},{2,1}}
  for _,d in ipairs(jumps) do
    local r,c=tr+d[1],tc+d[2]
    if inside(r,c) and b[r][c]==knight then return true end
  end

  local king = byColor=="w" and "K" or "k"
  for dr=-1,1 do for dc=-1,1 do
    if dr~=0 or dc~=0 then
      local r,c=tr+dr,tc+dc
      if inside(r,c) and b[r][c]==king then return true end
    end
  end end

  local rays={
    {-1,0,"r"},{1,0,"r"},{0,-1,"r"},{0,1,"r"},
    {-1,-1,"b"},{-1,1,"b"},{1,-1,"b"},{1,1,"b"}
  }
  for _,ray in ipairs(rays) do
    local dr,dc,kind=ray[1],ray[2],ray[3]
    local r,c=tr+dr,tc+dc
    local distance=1
    while inside(r,c) do
      local p=b[r][c]
      if p~="." then
        if colorOf(p)==byColor then
          local low=p:lower()
          if low==kind or low=="q" or (distance==1 and low=="k") then
            return true
          end
        end
        break
      end
      r,c=r+dr,c+dc
      distance=distance+1
    end
  end
  return false
end

local function inCheck(s, color)
  local r,c=findKing(s,color)
  if not r then return true end
  return isAttacked(s,r,c,enemy(color))
end

local function addMove(list, fr,fc,tr,tc,extra)
  local m={fr,fc,tr,tc}
  if extra then
    for k,v in pairs(extra) do m[k]=v end
  end
  list[#list+1]=m
end

local function pseudoMoves(s)
  local b, color=s.board,s.turn
  local out={}
  local knightDirs={{-2,-1},{-2,1},{-1,-2},{-1,2},{1,-2},{1,2},{2,-1},{2,1}}
  local kingDirs={{-1,-1},{-1,0},{-1,1},{0,-1},{0,1},{1,-1},{1,0},{1,1}}
  local rookDirs={{-1,0},{1,0},{0,-1},{0,1}}
  local bishopDirs={{-1,-1},{-1,1},{1,-1},{1,1}}

  for r=1,8 do for c=1,8 do
    local p=b[r][c]
    if p~="." and colorOf(p)==color then
      local low=p:lower()
      if low=="p" then
        local dir=color=="w" and -1 or 1
        local startRow=color=="w" and 7 or 2
        local promotionRow=color=="w" and 1 or 8
        local nr=r+dir
        if inside(nr,c) and b[nr][c]=="." then
          addMove(out,r,c,nr,c,{promotion=nr==promotionRow and "q" or nil})
          local nnr=r+2*dir
          if r==startRow and b[nnr][c]=="." then addMove(out,r,c,nnr,c,{double=true}) end
        end
        for _,dc in ipairs({-1,1}) do
          local nc=c+dc
          if inside(nr,nc) then
            if b[nr][nc]~="." and colorOf(b[nr][nc])~=color then
              addMove(out,r,c,nr,nc,{promotion=nr==promotionRow and "q" or nil})
            elseif s.ep and s.ep[1]==nr and s.ep[2]==nc then
              addMove(out,r,c,nr,nc,{ep=true})
            end
          end
        end
      elseif low=="n" then
        for _,d in ipairs(knightDirs) do
          local nr,nc=r+d[1],c+d[2]
          if inside(nr,nc) and (b[nr][nc]=="." or colorOf(b[nr][nc])~=color) then
            addMove(out,r,c,nr,nc)
          end
        end
      elseif low=="k" then
        for _,d in ipairs(kingDirs) do
          local nr,nc=r+d[1],c+d[2]
          if inside(nr,nc) and (b[nr][nc]=="." or colorOf(b[nr][nc])~=color) then
            addMove(out,r,c,nr,nc)
          end
        end
        local home=color=="w" and 8 or 1
        local enemyColor=enemy(color)
        if r==home and c==5 and not inCheck(s,color) then
          local ks=color=="w" and "K" or "k"
          local qs=color=="w" and "Q" or "q"
          local rook=color=="w" and "R" or "r"
          if s.castle[ks] and b[home][8]==rook and b[home][6]=="." and b[home][7]=="."
            and not isAttacked(s,home,6,enemyColor) and not isAttacked(s,home,7,enemyColor) then
            addMove(out,r,c,home,7,{castle="K"})
          end
          if s.castle[qs] and b[home][1]==rook and b[home][2]=="." and b[home][3]=="." and b[home][4]=="."
            and not isAttacked(s,home,4,enemyColor) and not isAttacked(s,home,3,enemyColor) then
            addMove(out,r,c,home,3,{castle="Q"})
          end
        end
      else
        local dirs = low=="r" and rookDirs or low=="b" and bishopDirs or kingDirs
        for _,d in ipairs(dirs) do
          local nr,nc=r+d[1],c+d[2]
          while inside(nr,nc) do
            if b[nr][nc]=="." then
              addMove(out,r,c,nr,nc)
            else
              if colorOf(b[nr][nc])~=color then addMove(out,r,c,nr,nc) end
              break
            end
            if low=="k" then break end
            nr,nc=nr+d[1],nc+d[2]
          end
        end
      end
    end
  end end
  return out
end

local function applyMove(s,m)
  local n=copyState(s)
  local b=n.board
  local fr,fc,tr,tc=m[1],m[2],m[3],m[4]
  local piece=b[fr][fc]
  local captured=b[tr][tc]
  b[fr][fc]="."
  if m.ep then
    b[fr][tc]="."
  end
  if m.castle then
    if tc==7 then b[tr][6]=b[tr][8]; b[tr][8]="."
    else b[tr][4]=b[tr][1]; b[tr][1]="." end
  end
  if m.promotion then
    b[tr][tc]=s.turn=="w" and "Q" or "q"
  else
    b[tr][tc]=piece
  end

  if piece=="K" then n.castle.K=false; n.castle.Q=false end
  if piece=="k" then n.castle.k=false; n.castle.q=false end
  if fr==8 and fc==8 or tr==8 and tc==8 and captured=="R" then n.castle.K=false end
  if fr==8 and fc==1 or tr==8 and tc==1 and captured=="R" then n.castle.Q=false end
  if fr==1 and fc==8 or tr==1 and tc==8 and captured=="r" then n.castle.k=false end
  if fr==1 and fc==1 or tr==1 and tc==1 and captured=="r" then n.castle.q=false end

  n.ep=nil
  if m.double then n.ep={(fr+tr)/2,fc} end
  if piece:lower()=="p" or captured~="." or m.ep then n.halfmove=0 else n.halfmove=n.halfmove+1 end
  if s.turn=="b" then n.fullmove=n.fullmove+1 end
  n.turn=enemy(s.turn)
  n.lastMove={fr,fc,tr,tc}
  return n
end

local function legalMoves(s)
  local out={}
  for _,m in ipairs(pseudoMoves(s)) do
    local n=applyMove(s,m)
    if not inCheck(n,s.turn) then out[#out+1]=m end
  end
  return out
end

local function sameMove(a,b)
  return a[1]==b[1] and a[2]==b[2] and a[3]==b[3] and a[4]==b[4]
end

local function gameStatus(s)
  local moves=legalMoves(s)
  if #moves==0 then
    if inCheck(s,s.turn) then
      return true, (s.turn=="w" and "BLACK" or "WHITE").." WINS BY CHECKMATE"
    end
    return true,"DRAW BY STALEMATE"
  end
  if s.halfmove>=100 then return true,"DRAW BY 50-MOVE RULE" end
  return false,(s.turn=="w" and "WHITE" or "BLACK").." TO MOVE"..(inCheck(s,s.turn) and " - CHECK!" or "")
end

local values={p=100,n=320,b=330,r=500,q=900,k=20000}
local function evaluate(s)
  local score=0
  for r=1,8 do for c=1,8 do
    local p=s.board[r][c]
    if p~="." then
      local v=values[p:lower()] or 0
      local center=7-(math.abs(4.5-r)+math.abs(4.5-c))*3
      if p:match("%u") then score=score+v+center else score=score-v-center end
    end
  end end
  return s.turn=="w" and score or -score
end

local function orderedMoves(s,moves)
  table.sort(moves,function(a,b)
    local function score(m)
      local target=s.board[m[3]][m[4]]
      local v=target~="." and (values[target:lower()] or 0) or 0
      if m.ep then v=100 end
      if m.promotion then v=v+800 end
      return v
    end
    return score(a)>score(b)
  end)
  return moves
end

local function minimax(s,depth,alpha,beta)
  local moves=legalMoves(s)
  if depth==0 or #moves==0 then
    if #moves==0 and inCheck(s,s.turn) then return -100000-depth end
    if #moves==0 then return 0 end
    return evaluate(s)
  end
  orderedMoves(s,moves)
  local best=-math.huge
  for _,m in ipairs(moves) do
    local score=-minimax(applyMove(s,m),depth-1,-beta,-alpha)
    if score>best then best=score end
    if score>alpha then alpha=score end
    if alpha>=beta then break end
  end
  return best
end

local function computerMove(s)
  local moves=orderedMoves(s,legalMoves(s))
  local bestMove,bestScore=nil,-math.huge
  local depth=2
  for _,m in ipairs(moves) do
    local score=-minimax(applyMove(s,m),depth-1,-math.huge,math.huge)
    if score>bestScore then bestScore=score; bestMove=m end
  end
  return bestMove
end

local state=initialState()
local running=true
local mode="local"
local selected=nil
local cursor={8,5}
local notice="Choose a mode: press 1 for local or 2 for computer."
local history={}
local boardX=2
local boardY=4
local cellW=4

local speaker = peripheral.find("speaker")
local musicEnabled = true
local musicFile = "music.dfpwm"

local function toggleMusic()
  speaker = peripheral.find("speaker")
  if not speaker then
    musicEnabled=false
    notice="No speaker peripheral detected."
    return
  end
  if not fs.exists(musicFile) then
    musicEnabled=false
    notice="Add music.dfpwm beside startup.lua to enable music."
    return
  end
  musicEnabled=not musicEnabled
  if not musicEnabled then
    pcall(function() speaker.stop() end)
    notice="Music paused."
  else
    notice="Music enabled."
  end
end

local function musicLoop()
  if not fs.exists(musicFile) then return end
  local ok, err = pcall(function()
    local dfpwm=require("cc.audio.dfpwm")
    while running do
      speaker=peripheral.find("speaker")
      if not speaker or not musicEnabled then
        os.pullEventRaw()
      else
        local decoder=dfpwm.make_decoder()
        local found=false
        for chunk in io.lines(musicFile,16*1024) do
          if not running or not musicEnabled then break end
          found=true
          local buffer=decoder(chunk)
          while running and musicEnabled and not speaker.playAudio(buffer) do
            os.pullEventRaw()
          end
        end
        if not found then
          notice="Music file is empty or unreadable."
          musicEnabled=false
        end
      end
    end
  end)
  if not ok then notice="Music error: "..tostring(err) end
end

local function saveGame()
  local payload={state=state,mode=mode}
  local f=fs.open("battle_chess.sav","w")
  if not f then notice="Could not open save file."; return end
  f.write(textutils.serialize(payload))
  f.close()
  notice="Game saved to battle_chess.sav"
end

local function loadGame()
  if not fs.exists("battle_chess.sav") then notice="No saved game found."; return end
  local f=fs.open("battle_chess.sav","r")
  local ok,data=pcall(textutils.unserialize,f.readAll())
  f.close()
  if ok and type(data)=="table" and data.state and data.state.board then
    state=data.state
    mode=data.mode or "local"
    selected=nil
    notice="Saved game loaded."
  else
    notice="Save file is invalid."
  end
end

local function put(x,y,text,fg,bg)
  if y<1 or y>H then return end
  term.setCursorPos(x,y)
  if fg then term.setTextColor(fg) end
  if bg then term.setBackgroundColor(bg) end
  term.write(text)
end

local function refreshDisplay()
  screen, displayType = chooseDisplay()
  term.redirect(screen)
  W, H = term.getSize()
  cellW = W >= 36 and 4 or 3
  cellH = (H >= 24 and W >= 36) and 2 or 1
  boardX = math.max(2, math.floor((W - 8 * cellW) / 2) + 1)
  boardY = (H >= 24) and 4 or 3
end

local function sameSquare(a,b) return a and b and a[1]==b[1] and a[2]==b[2] end

local function material(color)
  local values={p=1,n=3,b=3,r=5,q=9,k=0}
  local total=0
  for r=1,8 do for c=1,8 do
    local p=state.board[r][c]
    if p~="." and colorOf(p)==color then total=total+(values[p:lower()] or 0) end
  end end
  return total
end

local function draw()
  term.setBackgroundColor(colors.black)
  term.setTextColor(colors.white)
  term.clear()
  put(2,1,"BATTLE CHESS  |  CLASSIC EDITION",colors.yellow,colors.black)
  put(2,2,displayType=="monitor" and ("ARENA DISPLAY  "..W.."x"..H) or ("COMPUTER DISPLAY  "..W.."x"..H),colors.lightGray,colors.black)
  put(2,3,mode=="ai" and "RED: YOU   BLUE: COMPUTER" or "RED: WHITE   BLUE: BLACK  |  LOCAL DUEL",colors.cyan,colors.black)

  local legal=selected and legalMoves(state) or {}
  local targetSquares={}
  if selected then
    for _,m in ipairs(legal) do
      if m[1]==selected[1] and m[2]==selected[2] then targetSquares[m[3]..":"..m[4]]=true end
    end
  end
  local last=state.lastMove
  for r=1,8 do
    for c=1,8 do
      local x=boardX+(c-1)*cellW
      local y=boardY+(r-1)*cellH
      local bg=((r+c)%2==0) and colors.brown or colors.lightGray
      if last and ((last[1]==r and last[2]==c) or (last[3]==r and last[4]==c)) then bg=colors.orange end
      if targetSquares[r..":"..c] then bg=colors.lime end
      if selected and selected[1]==r and selected[2]==c then bg=colors.yellow end
      if cursor[1]==r and cursor[2]==c then bg=colors.cyan end
      local p=state.board[r][c]
      local fg=colorOf(p)=="w" and colors.white or colors.black
      if p~="." and p:lower()=="k" and inCheck(state,colorOf(p)) then bg=colors.red; fg=colors.white end
      local blank=string.rep(" ",cellW)
      for dy=0,cellH-1 do put(x,y+dy,blank,fg,bg) end
      if p~="." then
        local label=string.rep(" ",math.floor((cellW-1)/2))..p..string.rep(" ",cellW-math.floor((cellW-1)/2)-1)
        put(x,y+math.floor((cellH-1)/2),label,fg,bg)
      elseif targetSquares[r..":"..c] then
        put(x+math.floor(cellW/2),y+math.floor((cellH-1)/2),"·",colors.green,bg)
      end
    end
  end

  for c=1,8 do put(boardX+(c-1)*cellW+math.floor(cellW/2),boardY+8*cellH,files:sub(c,c),colors.white,colors.black) end
  for r=1,8 do put(boardX-2,boardY+(r-1)*cellH+math.floor((cellH-1)/2),tostring(9-r),colors.white,colors.black) end

  local done,status=gameStatus(state)
  local footer=boardY+8*cellH+2
  local redScore,blueScore=material("w"),material("b")
  put(2,footer,status,done and colors.orange or colors.lime,colors.black)
  put(2,footer+1,"RED MATERIAL: "..redScore.."     BLUE MATERIAL: "..blueScore,colors.white,colors.black)
  put(2,footer+2,"ARROWS Move  ENTER Select/Move  ESC Deselect",colors.cyan,colors.black)
  put(2,footer+3,"1 Local  2 Computer  R Restart  M Music  S Save  L Load  Q Quit",colors.lightGray,colors.black)
  local musicLabel=musicEnabled and "MUSIC ON" or "MUSIC OFF"
  put(math.max(2,W-#musicLabel-1),1,musicLabel,colors.yellow,colors.black)
  put(2,math.min(H,footer+4),notice:sub(1,math.max(1,W-3)),colors.yellow,colors.black)
  if mode=="ai" and state.turn=="b" and not done then
    put(math.max(2,W-20),2,"BLUE THINKING...",colors.lightBlue,colors.black)
  end
end

local function tryMove(m)
  state=applyMove(state,m)
  selected=nil
  notice="Move played."
end

local function handleSquare(r,c)
  cursor={r,c}
  local done=gameStatus(state)
  if done then return end
  if mode=="ai" and state.turn=="b" then return end
  local p=state.board[r][c]
  if selected then
    local found=nil
    for _,m in ipairs(legalMoves(state)) do
      if sameMove(m,{selected[1],selected[2],r,c}) then found=m; break end
    end
    if found then
      tryMove(found)
      if mode=="ai" and state.turn=="b" then
        draw()
        local reply=computerMove(state)
        if reply then tryMove(reply) end
      end
      return
    end
  end
  if p~="." and colorOf(p)==state.turn then
    selected={r,c}
    notice="Selected "..p..". Choose a destination."
  else
    selected=nil
    notice="That is not a legal destination."
  end
end

local function keyboardSelect()
  handleSquare(cursor[1],cursor[2])
end

local function moveCursor(dr,dc)
  cursor[1]=math.max(1,math.min(8,cursor[1]+dr))
  cursor[2]=math.max(1,math.min(8,cursor[2]+dc))
  notice="Cursor: "..files:sub(cursor[2],cursor[2])..(9-cursor[1])
end

local function restart()
  state=initialState()
  selected=nil
  notice="New game started."
end

local function gameLoop()
  while running do
    draw()
    local event={os.pullEvent()}
    local name=event[1]
    if name=="key" then
      local key=event[2]
      if key==keys.one then mode="local"; restart()
      elseif key==keys.two then mode="ai"; restart()
      elseif key==keys.r then restart()
      elseif key==keys.s then saveGame()
      elseif key==keys.l then loadGame()
      elseif key==keys.m then toggleMusic()
      elseif key==keys.q then running=false
      elseif key==keys.up then moveCursor(-1,0)
      elseif key==keys.down then moveCursor(1,0)
      elseif key==keys.left then moveCursor(0,-1)
      elseif key==keys.right then moveCursor(0,1)
      elseif key==keys.enter or key==keys.numPadEnter then keyboardSelect()
      elseif key==keys.escape then selected=nil; notice="Selection cleared." end
    elseif name=="mouse_click" then
      local x,y=event[3],event[4]
      local c=math.floor((x-boardX)/cellW)+1
      local r=math.floor((y-boardY)/cellH)+1
      if x>=boardX and x<boardX+8*cellW and r>=1 and r<=8 and c>=1 and c<=8 then
        handleSquare(r,c)
      end
    elseif name=="monitor_touch" then
      local x,y=event[3],event[4]
      local c=math.floor((x-boardX)/cellW)+1
      local r=math.floor((y-boardY)/cellH)+1
      if x>=boardX and x<boardX+8*cellW and r>=1 and r<=8 and c>=1 and c<=8 then
        handleSquare(r,c)
      end
    elseif name=="peripheral" or name=="peripheral_detach" or name=="monitor_resize" then
      refreshDisplay()
      speaker=peripheral.find("speaker")
    end
  end
end

parallel.waitForAll(gameLoop,musicLoop)
if speaker then pcall(function() speaker.stop() end) end

term.redirect(oldTerm)
term.setBackgroundColor(colors.black)
term.setTextColor(colors.white)
term.clear()
term.setCursorPos(1,1)
print("Battle Chess closed.")
