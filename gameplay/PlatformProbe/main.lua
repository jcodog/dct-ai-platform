local bridge=require("bridge")
local assign=require("assign")
local panel=require("company_panel")
local function try(fn)
  local ok,v=pcall(fn)
  if ok then return v end
end
local function valid(o) return o and try(function() return o:IsValid() end)==true end
local helpers=try(function() return require("UEHelpers") end)
local function player()
  local function own(pc) return valid(pc) and pc:IsLocalController() end
  -- The host of a co-op session has a controller for every player.
  local pc=helpers and try(helpers.GetPlayerController)
  if not own(pc) then pc=DCT.player() end
  if own(pc) then return pc end
end
local function hud()
  local pc=player()
  if pc then
    local h=try(function() return pc:GetHUD() end)
    return valid(h) and h or pc.MyHUD
  end
end
local gs,world,inventory,expires
local notice,version=nil,0
local modes
local cards=require("cards")
local page={mount=cards,order=2,title="AI Platform",first="Racks",second="Groups",glyph=0xE322,
  subtitle="Racks that work for your AI platform",headers=2,refresh=1500}
local function reset()
  gs,world,inventory,expires=nil,nil,nil,nil
  notice=nil
  if modes then modes.clear() end
  version=version+1
end
DCT.on("map_loaded",reset)
DCT.on("game_ready",function(state)
  if not valid(state) then return end
  local w=state:GetWorld()
  if not valid(w) then return end
  if world~=w:GetAddress() or not valid(gs) or gs:GetAddress()~=state:GetAddress() then
    reset()
    if bridge.newSave then bridge.newSave() end
  end
  gs,world=state,w:GetAddress()
end)
DCT.on_spawn("DCTServerRack",function() inventory=nil end)
local function current(o)
  if not world or not valid(o) then return false end
  local w=o:GetWorld()
  return valid(w) and w:GetAddress()==world
end
-- Before the game is asked to change a rack: a demolished rack still looks valid to UE4SS
-- for up to a minute. DCT.valid asks the engine as well, so it is only used here.
local function usable(o) return current(o) and DCT.valid(o) end
local function racks()
  if not inventory or os.time()>=expires then
    inventory={}
    for _,r in ipairs(DCT.find_all("DCTServerRack")) do
      if current(r) then table.insert(inventory,r) end
    end
    table.sort(inventory,function(x,y) return x:GetAddress()<y:GetAddress() end)
    expires=os.time()+15
  end
  return inventory
end
local function members(group)
  local list={}
  for _,r in ipairs(racks()) do
    if current(r) and (group~=nil and r.RackGroup==group and assign.available(r) or group==nil and assign.assigned(r)) then
      list[#list+1]=r
    end
  end
  return list
end
local function run(fn)
  local ok,result=pcall(function()
    assert(bridge.active() and current(gs),"Load a save with code changes enabled.")
    return fn()
  end)
  if not ok then
    DCT.warn("AI Platform: %s",tostring(result))
    result=tostring(result):gsub("^.-%.lua:%d+: ","")
  end
  notice=result
  page.refresh=25
  return ok,notice
end
local function report(verb,n)
  -- A guest can only ask. modes.status() then tells what became of it.
  return bridge.host() and verb.." "..n.." racks" or modes.status()
end
local function toggle(list)
  assert(#list>0,"No racks in this group")
  local release=false
  for _,r in ipairs(list) do
    assert(usable(r),"Rack no longer available")
    if assign.assigned(r) then release=true end
  end
  if release then return report("Released",modes.release(list)) end
  for _,r in ipairs(list) do
    assert(assign.eligible(r),"Clear active projects, Mining or Cloud and wait for mode changes first.")
  end
  local n=modes.assign(list)
  assert(n>0,"The game refused AI Platform.")
  return report("Assigned",n)
end
local function val(n) return type(n)=="number" and ("%.1f"):format(n) or "Unavailable" end
-- The platform runs on the best own model (the starter model has tier 0) until the player
-- picks another one. The game's active model only matters for new projects.
local chosen,restored=-1,nil
-- A guest gets the name of the model in use from the game. Its own game screens pick a model
-- themselves, so platform.dll has to know it there as well.
local followed
local function follow(list)
  local platform=gs.Platform
  local name=valid(platform) and try(function() return platform.State.ModelName:ToString() end)
  if list.best and name and name~="" and name~=list.best.name then
    for _,item in ipairs(list) do if item.name==name then list.current=item; break end end
  end
  local id=list.current and list.current~=list.best and list.current.id or -1
  if followed~=version..":"..id and bridge.active() then
    bridge.followModel(id)
    followed=version..":"..id
  end
end
local function models()
  local lab,list=gs.ModelLab,{}
  if not valid(lab) then return list end
  lab.Models:ForEach(function(_,entry)
    local m=entry:get()
    local item={id=m.Id,name=m.Name:ToString(),quality=m.Quality,own=m.Tier>0}
    list[#list+1]=item
    if item.own and (not list.best or item.quality>list.best.quality) then list.best=item end
    -- The first own model never changes its luck or training, so it tells playthroughs apart.
    if item.own and (not list.first or item.id<list.first) then
      list.first=item.id
      list.key=("%d %s %.6f"):format(item.id,tostring(m.TrainingTokens),m.Luck)
    end
  end)
  list.current=list.best
  if not bridge.host() then follow(list); return list end
  if list.key and restored~=version and bridge.active() then
    chosen=bridge.restoreModel(list.key)
    restored=version
  end
  for _,item in ipairs(list) do if list.best and restored==version and item.id==chosen then list.current=item end end
  return list
end
local function pick(id)
  local list=models()
  assert(list.key and restored==version,"Train your own model first.")
  -- The best one stays automatic: a better model takes over by itself.
  chosen=id==list.best.id and -1 or id
  bridge.setModel(list.key,chosen)
  for _,item in ipairs(list) do if item.id==id then return item.name.." now runs your AI platform" end end
end
local function snapshot(data,selected)
  local result={supply={},drain={}}
  local function row(list,style,fn,title,...)
    local item={style=style,cells={title,...}}
    if fn then
      item.key=title
      item.style="control"
      item.onClick=function() run(fn) end
    end
    list[#list+1]=item
  end
  local single,groups=result.supply,result.drain
  -- What cards.lua shows. The rows are for another mod's panel that hosts this page.
  local view={racks={},groups={},tiles={}}
  result.view=view
  if not bridge.active() or not current(gs) then
    view.fault=bridge.message or "Load a save to see your racks."
    row(single,"fault",nil,bridge.message)
    return result
  end
  local list=models()
  local active=list.current
  local model=active and active.name
  -- A guest adds up the racks itself, only the host runs the production.
  local host=bridge.host()
  local output=host and bridge.output() or selected.output or 0
  local platform=gs.Platform
  local state=valid(platform) and platform.State
  local used=state and state.ServedPerSecond
  if type(used)~="number" then used=nil end
  local info=notice or modes.status() or (state and state.bFounded and "Select an idle rack or group to route its output." or "Found your platform in the game to start serving.")
  notice=nil
  view.note=info
  view.tiles={output={value=val(output),unit="tok/s"},
    used={value=val(used),unit=used and "tok/s",part=used and output>0 and used/output or 0},
    unused={value=used and val(math.max(0,output-used)) or "-",unit=used and "tok/s"},
    model={value=model or "None",unit=active and ("x%.2f  "):format(active.quality)..
      (active==list.best and "best model" or not active.own and "starter model" or host and "your choice" or "host's choice") or "train one in the Model Lab"}}
  for i,item in ipairs(list) do
    if host and item==active then
      local function step(other) return other and function() run(function() return pick(other.id) end) end end
      view.tiles.model.previous,view.tiles.model.next=step(list[i-1]),step(list[i+1])
    end
  end
  if selected.assigned then
    view.release=function() run(function() return report("Released",modes.release(members())) end) end
  end
  local function controls(rows)
    row(rows,"heading",nil,"Production","From racks","Used","Unused","")
    row(rows,"section",nil,("%d assigned racks with output"):format(selected.count),
      val(output).." tok/s",val(used)..(used and " tok/s" or ""),
      used and val(math.max(0,output-used)).." tok/s" or "","")
    row(rows,"detail",nil,info)
    row(rows,"section",nil,"Model    "..(model or "None"),"","","",model and (active==list.best and "Best model" or host and "Your choice" or "Host's choice") or "")
    if not model then row(rows,"detail",nil,"Train your own model in the Model Lab first.") end
    if selected.assigned then
      row(rows,"stage",function()
        return report("Released",modes.release(members()))
      end,"Release all racks","","","","Release")
    end
  end
  controls(single)
  controls(groups)
  row(single,"heading",nil,"Rack","Group","Tokens/s","Workload","AI Platform")
  row(groups,"heading",nil,"Group","Racks","Assigned","Busy","AI Platform")
  local byGroup,ids={},{}
  for _,device in ipairs(data) do
      local r,free,mode,group,name=device.r,device.free,device.mode,device.group,device.name
      local target=r
      local clickable=device.assigned or free
      view.racks[#view.racks+1]={name=name,group=group,letter=type(group)=="number" and group>0 and assign.group(group) or "No group",
        rate=device.rate.." tok/s",mode=mode=="Platform" and "AI Platform" or mode,
        action=device.assigned and "Release" or free and "Assign" or "Unavailable",
        fn=clickable and function() run(function() return toggle({target}) end) end}
      row(single,"stage",(device.assigned or free) and function() return toggle({target}) end or nil,
        name,assign.group(group),device.rate,mode,
        device.assigned and "Release" or free and "Assign" or "Unavailable")
      if type(group)=="number" and group>0 and device.available then
        if not byGroup[group] then
          byGroup[group]={count=0,busy=0,assigned=0}
          ids[#ids+1]=group
        end
        local g=byGroup[group]
        g.count=g.count+1
        if not free and not device.assigned then g.busy=g.busy+1 end
        if device.assigned then g.assigned=g.assigned+1 end
      end
  end
  table.sort(ids)
  for _,id in ipairs(ids) do
    local key,g=id,byGroup[id]
    view.groups[#view.groups+1]={name=assign.group(id),group=id,rate=g.assigned.." / "..g.count.." racks",
      action=g.assigned>0 and "Release" or "Assign",fn=function() run(function() return toggle(members(key)) end) end}
    row(groups,"stage",function() return toggle(members(key)) end,assign.group(id),
      tostring(g.count),tostring(g.assigned),tostring(g.busy),g.assigned>0 and "Release" or "Assign")
  end
  if #data==0 then view.note="Build a rack to supply the platform." end
  if #ids==0 then view.groupNote="Give a producing rack a group letter in its server panel." end
  if #data==0 then row(single,"detail",nil,"Build a rack to supply the platform.") end
  if #ids==0 then row(groups,"detail",nil,"Give a producing rack a group letter in its server panel.") end
  return result
end

-- Keep UE calls on ModKit's game thread. Large rack lists are read in batches.
local function render()
  page.refresh=1500
  local data,selected={},{count=0}
  if not current(gs) or not bridge.active() then return snapshot(data,selected) end
  local list,index=racks(),1
  local function step()
    if not current(gs) then return snapshot({}, {count=0}) end
    for i=index,math.min(index+5,#list) do
      local r=list[i]
      if current(r) then
        local name=r.CustomRackName:ToString()
        if name=="" then name=try(function() return r.RackName:ToString() end) or "Rack" end
        local free=assign.eligible(r)
        local mode=({[0]="Projects",[1]="Mining",[2]="Cloud"})[r.RackMode] or "Busy"
        local rate=r:GetTokensPerSecond()
        if free then mode="Idle" end
        local assigned=assign.assigned(r)
        if rate<=0 then free=false; mode="No output" end
        if assigned then
          selected.assigned=true
          mode=r.RackMode==assign.MODE and "Platform" or "Project first"
          if rate>0 then selected.count=selected.count+1 else mode="Paused" end
          if r.RackMode==assign.MODE then selected.output=(selected.output or 0)+math.max(0,rate) end
        end
        data[#data+1]={r=r,assigned=assigned,free=free,mode=mode,group=r.RackGroup,name=name,
          rate=val(rate),available=rate>0 or assigned}
      end
    end
    index=index+6
    if index<=#list then return step end
    return snapshot(data,selected)
  end
  return step
end

page.render=render
page.generation=function() return version end
panel.start(page)
modes=require("modes")(assign,usable,player,bridge.host)
require("platform_page")(hud,bridge)
-- After a load the choice has to apply without opening the page.
-- A guest follows the host's choice, which can change at any time.
local nextFollow=0
DCT.every(1000,function()
  if not current(gs) or not bridge.active() then return end
  if bridge.host() then
    if restored~=version then try(models) end
  elseif os.time()>=nextFollow or os.time()<nextFollow-5 then
    nextFollow=os.time()+5
    try(models)
  end
end)
DCT.every(200,function() modes.tick() end)
