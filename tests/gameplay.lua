-- UI integration with simulated UE objects. Native accounting has its own test.
local dir=arg[1] or "gameplay/PlatformProbe"
package.path=dir.."/?.lua;PlatformProbe/?.lua;"..package.path
local object,methods,root,pc,hud,timers,events,open=assert(loadfile("tests/panel.lua"))("gameplay")
local clicks,hooks={},{}
function methods:GetContent() return self.content end
function methods:GetFullName() return self.kind end
function pc:IsLocalController() return true end
function pc:GetHUD() return hud end
function hud:IsCompanyMenuOpen() return true end

local world=object("World")
function methods:GetWorld() return world end
function FString(s) return {ToString=function() return s end} end
local state=object("GameState")
local lab=object("Lab")
state.ModelLab=lab
state.Platform=object("Platform")
state.Platform.State={bFounded=true,ServedPerSecond=13}
lab.ActiveModelId=0
local qualities={9,2,3,3}
lab.Models={ForEach=function(_,fn)
  -- The starter model has tier 0. The platform never uses it.
  for id,quality in ipairs(qualities) do
    fn(id,{get=function() return {Id=id-1,Tier=id-1,Name=FString("Model"..id-1),Quality=quality,
      TrainingTokens=id*1000,Luck=id/8} end})
  end
end}
function pc:ServerSetActiveModel() error("the model for projects is not ours to change") end
local racks={}
for i=1,3 do
  local r=object("Rack")
  r.CustomRackName=FString("Node"..i)
  r.bAssignmentPinned=i==2
  r.RackMode,r.PendingRackMode,r.AssignedProjectId=0,0,-1
  r.RackGroup=i==3 and 2 or 1
  function r:GetTokensPerSecond() return 100 end
  function r:GetAddress() return i end
  racks[i]=r
end
local commands={}
-- Like the game: at once, or after the running project. Cloud can keep a rack.
local rented={}
local function switch(r,mode)
  assert(mode>=0 and mode<=3)
  if rented[r] and mode~=2 then return end
  r.PendingRackMode=mode
  if r.AssignedProjectId==-1 then r.RackMode=mode end
end
function pc:ServerSetRackMode(r,mode)
  table.insert(commands,{"rack",r,mode})
  switch(r,mode)
end
function pc:ServerSetRackGroupMode(id,mode)
  table.insert(commands,{"group",id,mode})
  for _,r in ipairs(racks) do if r.RackGroup==id then switch(r,mode) end end
end
local function finishProjects()
  for _,r in ipairs(racks) do r.AssignedProjectId=-1; r.RackMode=r.PendingRackMode end
  timers[2]()
end
DCT.find_all=function() return racks end
-- Like DCT.valid: a demolished rack still answers IsValid() for a while, the engine knows better.
local gone={}
DCT.valid=function(o) return o~=nil and not gone[o] end
local spawned
DCT.on_spawn=function(_,fn) spawned=fn end
DCT.hook=function(name,fn) hooks[name]=fn end
DCT.key=function(_,fn) clicks[#clicks+1]=fn end
local expected="Clear active"
DCT.warn=function(fmt,err) if not (fmt..tostring(err)):find(expected) then error(err) end end
local enabled,choice,isHost=true,{saved=-1},true
package.loaded.bridge={active=function() return enabled end,host=function() return isHost end,
  output=function() assert(isHost,"only the host counts the output"); return 200 end,
  followModel=function(id) assert(not isHost); choice.followed=id; choice.follows=(choice.follows or 0)+1 end,
  restoreModel=function(key) choice.key=key; choice.restored=(choice.restored or 0)+1; return choice.saved end,
  setModel=function(key,id) assert(key==choice.key); choice.saved=id end}
dofile(dir.."/main.lua")
events.game_ready(state)
local function tick()
  for i=1,28 do timers[1]() end
end
local function press(w)
  w.hovered=true
  for _,fn in ipairs(clicks) do fn() end
  w.hovered=false
  tick()
end
open()
tick()
press(root.Rail.ItemBox.children[1].children[2].content)
for _=1,3 do tick() end
-- The page works like the player sees it: texts, and buttons with a caption.
local page=root.Pages.active
local function texts(w,list,off)
  if w.visibility==1 then return list end
  if type(w.text)=="string" and w.text~="" and not w.text:find("^\238") then list[#list+1]=w.text end
  if w.content then texts(w.content,list) end
  for _,child in ipairs(w.children) do texts(child,list) end
  return list
end
local function content(w) return table.concat(texts(w or page,{}),"|") end
local function has(text,w) assert(content(w):find(text,1,true),"missing "..text.." in "..content(w)) end
local tiles,cards=page.children[1].children,page.children[2].children
local function list(card) return card.content.children[3].children end
-- Presses the last clickable box in w that shows the caption.
local function button(w,caption)
  local found
  local function walk(x)
    if x.visibility==1 then return end
    if x.kind=="Border" and x.visibility==0 and content(x)==caption then found=x end
    if x.content then walk(x.content) end
    for _,child in ipairs(x.children) do walk(child) end
  end
  walk(w)
  return found
end
local function rowOf(name)
  for _,card in ipairs(cards) do
    for _,r in ipairs(list(card)) do if r.visibility~=1 and content(r):find(name,1,true) then return r end end
  end
end
local function selectRow(text)
  local r=assert(rowOf(text),"No row: "..text)
  press(assert(button(r,"Assign") or button(r,"Release"),"Nothing to press: "..text))
end
-- Names and pins belong to the game and the player. Returns the racks in platform mode.
local pins={false,true,false}
local function platform()
  local list=""
  for i,x in ipairs(racks) do
    assert(x.CustomRackName:ToString()=="Node"..i and x.bAssignmentPinned==pins[i],"names and pins must stay untouched")
    if x.PendingRackMode==3 then list=list..i end
  end
  return list
end
has("From racks|200.0|tok/s",tiles[1])
has("Used|13.0|tok/s",tiles[2])
has("Unused|187.0|tok/s",tiles[3])
has("Node1|Group A|100.0 tok/s|Idle|Assign",rowOf("Node1"))
has("Group A|0 / 2 racks|Assign",cards[2])
assert(not button(page,"Release all") and not content():find("1 / 1",1,true))
selectRow("Node1")
assert(platform()=="1" and racks[1].RackMode==3)
has("AI Platform|Release",rowOf("Node1"))
has("Assigned 1 racks",cards[1])
assert(not pcall(selectRow,"Assigned production"),"all output goes to the platform, there is nothing to set")
-- The player can pick every model, the starter too. The model for projects stays as it is.
local function side(i) return tiles[4].content.content.children[i].content end
has("Model2|x3.00  best model",tiles[4])
assert(choice.key=="1 2000 0.250000" and choice.restored==1)
press(side(3)); has("Model1|x2.00  your choice",tiles[4]); assert(choice.saved==1)
has("Model1 now runs your AI platform",cards[1])
press(side(3)); has("Model0|x9.00  starter model",tiles[4]); assert(choice.saved==0)
press(side(3)); assert(choice.saved==0,"nothing before the first model")
-- Another load of the same game keeps the choice, even with the page closed.
world=object("World"); events.game_ready(state); timers[3]()
assert(choice.restored==2 and choice.saved==0)
for i=1,4 do tick() end
has("Model0|x9.00  starter model",tiles[4])
press(side(4)); press(side(4)); has("Model2|x3.00  best model",tiles[4])
assert(choice.saved==-1,"the best model stays automatic")
press(side(4)); has("Model3|x3.00  your choice",tiles[4]); assert(choice.saved==3)
press(side(3)); assert(choice.saved==-1)
assert(lab.ActiveModelId==0 and platform()=="1")
qualities={9}
for i=1,4 do tick() end
has("None|train one in the Model Lab",tiles[4])
selectRow("Node1")
assert(platform()=="" and racks[1].RackMode==0)
racks[2].AssignedProjectId=7
pcall(selectRow,"0 / 2 racks")
assert(platform()=="","a busy rack blocks the group on this page")
racks[2].AssignedProjectId=-1
for i=1,4 do tick() end
selectRow("0 / 2 racks")
assert(platform()=="12")
press(button(page,"Release all"))
assert(platform()=="" and not button(page,"Release all"))
-- The game may refuse. Then nothing may look assigned.
rented[racks[1]],expected=true,"refused AI Platform"
pcall(selectRow,"Node1")
assert(platform()=="" and racks[1].RackMode==0)
rented,expected={},"Clear active"
-- A rack that was just demolished: no request may go to the game for it.
gone[racks[1]],expected=true,"no longer available"
local sent=#commands
pcall(selectRow,"Node1")
assert(#commands==sent and racks[1].PendingRackMode==0)
gone,expected={},"Clear active"
-- A guest: the requests go to the host, and the game sends the answer back later.
do
  local now,realTime=5000,os.time
  os.time=function() return now end
  local inbox,stock={},pc.ServerSetRackMode
  local function answer() for _,m in ipairs(inbox) do switch(m[1],m[2]) end; inbox={} end
  function pc:ServerSetRackMode(r,mode) inbox[#inbox+1]={r,mode} end
  -- A controller of another player must never be used.
  local other=object("OtherController")
  function other:IsLocalController() return false end
  local helpers,player=package.loaded.UEHelpers.GetPlayerController,DCT.player
  package.loaded.UEHelpers.GetPlayerController=function() return other end
  DCT.player=function() return pc end
  isHost,qualities=false,{9,2,3,3}
  local saves=choice.saved
  state.Platform.State.ModelName=FString("Model1")
  world=object("World"); events.game_ready(state); timers[3]()
  assert(choice.followed==1 and choice.follows==1 and choice.saved==saves)
  timers[3](); assert(choice.follows==1)
  for i=1,6 do tick() end
  has("From racks|0.0|tok/s",tiles[1])
  has("Model1|x2.00  host's choice",tiles[4])
  press(side(3)); press(side(4)); assert(choice.saved==saves,"the host picks the model")
  selectRow("Node1")
  assert(platform()=="" and #inbox==0)
  has("Waiting for the host: 1 racks",cards[1])
  selectRow("Node3")
  has("Waiting for the host: 2 racks",cards[1])
  timers[4](); assert(#inbox==2 and inbox[1][1]==racks[1] and inbox[1][2]==3)
  answer(); for i=1,4 do tick() end
  assert(platform()=="13" and not content():find("Waiting",1,true))
  has("From racks|200.0|tok/s",tiles[1])
  press(button(page,"Release all")); timers[4](); answer(); for i=1,4 do tick() end
  assert(platform()=="")
  -- The host refuses or has no such mod.
  selectRow("Node1"); timers[4](); inbox={}
  now=now+7; for i=1,4 do tick() end
  has("The host did not switch 1 racks",cards[1])
  now=now+7; for i=1,4 do tick() end
  assert(platform()=="" and not content():find("did not switch",1,true))
  -- Large requests are spread out, and a new map drops what is left.
  local modes=dofile(dir.."/modes.lua")(dofile(dir.."/assign.lua"),function() return true end,function() return pc end,function() return false end)
  local many={}
  for i=1,12 do many[i]={PendingRackMode=0,GetAddress=function() return i end} end
  assert(modes.assign(many)==12); modes.tick(); assert(#inbox==5); modes.tick(); assert(#inbox==10)
  assert(modes.release({many[12]})==0)
  modes.clear(); modes.tick(); assert(#inbox==10 and not modes.status())
  -- The host picks the best model again.
  state.Platform.State.ModelName=FString("Model2"); now=now+6; timers[3]()
  assert(choice.followed==-1)
  isHost,qualities=true,{9}
  os.time,pc.ServerSetRackMode,DCT.player=realTime,stock,player
  package.loaded.UEHelpers.GetPlayerController=helpers
  world=object("World"); events.game_ready(state); timers[3]()
  for i=1,6 do tick() end
end
-- Many racks: ten at a time, and no new widgets once the pages were seen.
for i=4,23 do
  local r=setmetatable({CustomRackName=FString("Node"..i),bAssignmentPinned=false,GetAddress=function() return i end},{__index=racks[3]})
  r.RackMode,r.PendingRackMode,r.AssignedProjectId,r.RackGroup=0,0,-1,0
  racks[i],pins[i]=r,false
end
spawned()
for i=1,6 do tick() end
has("1 / 3",cards[1])
assert(rowOf("Node10") and not rowOf("Node11"))
local function arrow(i)
  local head=cards[1].content.children[1].content.children
  return head[i].content
end
press(arrow(5)); assert(rowOf("Node11|") and rowOf("Node20") and not rowOf("Node10"))
press(arrow(5)); assert(rowOf("Node23") and not rowOf("Node20"))
has("No group",rowOf("Node23"))
local count,make=0,StaticConstructObject
StaticConstructObject=function(...) count=count+1; return make(...) end
press(arrow(3)); for i=1,8 do tick() end
assert(count==0 and rowOf("Node11|"),"pages reuse their rows")
StaticConstructObject=make
for i=#racks,4,-1 do racks[i]=nil end
spawned()
for i=1,4 do tick() end
assert(rowOf("Node3") and not rowOf("Node4") and not content():find(" / 3",1,true))
-- The rack menu belongs to the game.
local service=object("Service")
function service:IsVisible() return true end
service.ModeSelector=object("Selector")
local box=object("VerticalBox")
box:add(service.ModeSelector)
hud.RackServiceWidget=service
timers[2]()
assert(#box.children==1 and service.ModeSelector.visibility~=1)
assert(not next(hooks),"no hooks into the rack menu")
local ops=object("AgentConsole")
hud.AgentConsoleWidget=ops
function ops:IsVisible() return true end
ops.Pages=object("WidgetSwitcher")
local compute=object("Compute")
compute.GroupBox=object("GroupBox")
local stack=object("VerticalBox")
stack:add(compute.GroupBox)
ops.Pages.active=compute
timers[2]()
assert(#stack.children==1 and compute.GroupBox.visibility~=1,"the group list belongs to the game")
-- The platform page keeps the game's value. Only the track goes.
local overview=object("Platform")
overview.PlatformCard,overview.CapacityShare=object("Card"),object("Share")
local slider=object("Slider")
overview.CapacitySlider=slider
for _,name in ipairs({"TrackSize","Bar","ThumbSize","TickLayer","MinIconBox","MaxIconBox","ValueSize"}) do
  slider[name]=object(name)
  slider[name].visibility=0
end
slider.visibility,overview.CapacityShare.visibility,slider.MinIconBox.visibility=0,0,1
local scroll=object("ScrollBox")
scroll:add(overview)
ops.Pages.active=scroll
local built,construct=0,StaticConstructObject
StaticConstructObject=function(...) built=built+1; return construct(...) end
timers[2]()
local function hidden(on)
  local state=on and 2 or 0
  return slider.visibility==(on and 3 or 0) and slider.TrackSize.visibility==state and slider.Bar.visibility==state and
    slider.ThumbSize.visibility==state and overview.CapacityShare.visibility==state and
    slider.MinIconBox.visibility==1 and slider.ValueSize.visibility==0
end
assert(hidden(true))
enabled=false
timers[2]()
assert(hidden(false),"without routing the stock slider is back")
enabled=true
timers[2]()
assert(hidden(true) and built==0 and #scroll.children==1,"nothing is added to the page")
print("Systems page, stock rack and group selectors, refusals, untouched names, capacity value, and model checks passed.")
