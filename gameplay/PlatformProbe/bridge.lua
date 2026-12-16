-- ModKit loads the DLL for enabled mods. The player still approves code patches.
-- ModKit validates, activates and reverses the patches. Disk replacements are inert.
local patches=require("dctmk.patches")
local util=require("dctmk.util")
local M={message="Waiting for ModKit"}
-- Size and offset of every entry in production.json. The first four call platform.dll,
-- the next four raise the highest rack mode the game accepts from 2 to 3. Then four
-- add AI Platform to the game's own group selector on the Compute page, and three do the
-- same for the rack menu and keep the capacity on the platform page readable. The last one
-- decides which model serves the platform.
local SITES={{25,0},{62,0},{12,6},{12,6},{1,2},{1,1},{1,3},{1,3},{13,9},{53,0},{15,0},{1,0},{28,0},{1,0},{2,0},{39,0},{1,3},{13,0}}
-- One DLL call takes several milliseconds, so one answer serves for two seconds.
local KEEP=2
local lib,prepared,group,state,confirmed
-- Why the mod is off, in words for the warning when a save loads. nil while nothing went wrong.
local reason="it could not start. See UE4SS.log."

local function patchesApproved() return DCT.patch_state().approved end

local function call(name,text)
  local answer,reason=lib.call(name,text)
  return assert(answer,name..": "..tostring(reason or "refused"))
end

local function prepare()
  local loadError
  lib,loadError=DCT.dll("platform.dll")
  if not patchesApproved() then
    M.message="Enable code changes for AI Platform Control in the launcher and restart."
    reason="its code changes are not approved in the launcher."
    return
  end
  if not lib then
    M.message="platform.dll not loaded: "..tostring(loadError or "check UE4SS.log")
    reason="platform.dll did not load. See UE4SS.log."
    return
  end
  local answer,failure=lib.call("ai_bind")
  if not answer then reason="this version of the game is not supported yet. Look for an update of the mod." end
  assert(answer,failure or "Unsupported executable. Requires DCT build 27393617.")
  local replacements={}
  for line in answer:gmatch("[^\n]+") do replacements[#replacements+1]=line end
  assert(#replacements==#SITES,"Unexpected platform.dll answer")
  for i,site in ipairs(SITES) do
    assert(#replacements[i]==site[1]*3-1,"Unexpected platform.dll answer")
  end
  prepared=replacements
end
-- Hash the executable before ModKit registers this mod's patch group.
-- Other mods may request a sync as soon as mods_loaded starts.
local ready,failure=pcall(prepare)

local function bind()
  assert(ready,failure)
  if not prepared then return end
  local target
  for _,g in ipairs(patches.groups) do
    if g.mod==DCT.mod.id and g.file=="production.json" then target=g end
  end
  assert(target and target.state=="loaded" and #target.items==#SITES,"Missing production patch group")
  for i,site in ipairs(SITES) do
    local item=target.items[i]
    assert(item.offset==site[2] and item.expect==item.replace and #item.expect==site[1]*3-1 and
      item.find:sub(site[2]*3+1,(site[2]+site[1])*3-1)==item.expect,
      "Unexpected platform patch layout")
  end
  call("ai_reset")
  for i,bytes in ipairs(prepared) do target.items[i].replace=bytes end
  group=target
  reason=nil
  DCT.log("platform.dll bound for build 27393617")
  M.message="Waiting for a save to load"
  -- ModKit applies patches at the first map load it sees. A save opened right after the
  -- start is read before that, and its platform racks would turn into Projects racks.
  -- Safe here since ModKit 0.5.2, which starts no timers before all mods are loaded.
  -- Guests need them too: their menus, and the check before they ask the host. The parts
  -- that count and pay tokens only run on the host, like the game's own production.
  patches.sync(function(id) return id==DCT.mod.id end)
end
DCT.on("mods_loaded",function()
  local ok,err=pcall(bind)
  if not ok then M.message=tostring(err); DCT.warn("%s",M.message) end
end)
function M.newSave()
  state=nil
  if group then call("ai_reset") end
end
DCT.on("map_loaded",M.newSave)
DCT.on("data_reloaded",function()
  group,state=nil,nil
  M.message="Code changes unloaded. Restart the game to resume AI routing."
  reason="its code changes were unloaded. Restart the game."
end)

function M.active()
  if not group then return false end
  if group.state=="failed" then M.message="ModKit rejected the production changes. Check UE4SS.log." end
  local applied=group.state=="active"
  for _,item in ipairs(group.items) do applied=applied and item.active end
  if not applied then
    confirmed,state=nil,nil
    return false
  end
  local now=os.time()
  if not state or now-state.at>=KEEP or now<state.at then
    local ok,answer=pcall(call,"ai_state")
    local live,output=tostring(answer):match("^([01]) ([%d%.]+)$")
    state={at=now,live=ok and live=="1",output=tonumber(output)}
  end
  if not state.live then
    M.message="Routing disabled. Live patch mismatch. Restart the game."
    if confirmed~=false then DCT.warn("%s",M.message) end
    confirmed=false
    return false
  end
  if not confirmed then DCT.log("Verified live rack mode, token routing and platform payment instructions") end
  confirmed=true
  return true
end

-- After a game update the mod stays off, and the game loads AI Platform racks as Projects
-- racks. Once the save is written again, the assignments are gone. Say so in the game,
-- not only in the log. The text is for the warning shown when a save loads.
function M.warning()
  if M.active() then return nil end
  local why=reason or (group and group.state=="failed" and "ModKit refused its code changes. See UE4SS.log.")
    or "its code changes are not active. Restart the game."
  local text="AI Platform Control is off: "..why
  if M.host() then text=text.." Saving now turns AI Platform racks into Projects racks." end
  return text
end
-- The patches are in place well before a save has loaded. A few seconds later the game's
-- notification corner is ready as well.
DCT.on("game_ready",function()
  DCT.after(5000,function()
    local text=M.warning()
    if text then DCT.warn("%s",text); DCT.toast(text,"warning") end
  end)
end)

-- Single player or the host of a co-op session. Only the host produces, pays and decides.
function M.host() return DCT.has_authority() end

-- Tokens per second that all platform racks supply right now. Only the host counts them.
function M.output()
  assert(M.active(),M.message)
  return state.output
end

-- The model for the platform: its id, or -1 for the best one. The game's save has no place
-- for it, so the choice is kept in a file of its own, one line per playthrough.
local function choices()
  local list={}
  for key,id in (util.read_file(util.join(patches.mods_dir,"_PlatformProbe_models.txt")) or ""):gmatch("([^\r\n\t]+)\t(%d+)") do
    list[key]=tonumber(id)
  end
  return list
end
function M.restoreModel(key)
  local id=choices()[key] or -1
  call("ai_model",tostring(id))
  return id
end
-- A guest shows the model of the host and stores nothing.
function M.followModel(id) call("ai_model",tostring(id)) end
function M.setModel(key,id)
  assert(M.active(),M.message)
  assert(M.host(),"Only the host picks the model.")
  call("ai_model",tostring(id))
  local list,lines=choices(),{}
  list[key]=id>=0 and id or nil
  for k,v in pairs(list) do lines[#lines+1]=k.."\t"..v.."\n" end
  table.sort(lines)
  if not util.write_file(util.join(patches.mods_dir,"_PlatformProbe_models.txt"),table.concat(lines)) then
    DCT.warn("The model choice could not be saved")
  end
end
return M
