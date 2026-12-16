-- Code approval, the ModKit patch group and the live check, with a simulated DLL.
package.path="gameplay/PlatformProbe/?.lua;"..package.path
local function hex(n,size) return (("%02X "):format(n):rep(size):gsub(" $","")) end
local SITES={{25,0},{62,0},{12,6},{12,6},{1,2},{1,1},{1,3},{1,3},{13,9},{53,0},{15,0},{1,0},{28,0},{1,0},{2,0},{39,0},{1,3},{13,0}}
local function bound()
  local lines={}
  for i,site in ipairs(SITES) do lines[i]=hex(i,site[1]).."\n" end
  return table.concat(lines)
end
local codeApproved,dllReason,bindAnswer=false,"not approved",bound()
local calls,answer={},"0 0.000"
local clock=1000
local files={}
local realTime=os.time
os.time=function() return clock end
package.loaded["dctmk.util"]={join=function(a,b) return a.."/"..b end,trim=function(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end,
  write_file=function(path,text) assert(path=="mods/_PlatformProbe_models.txt"); files[path]=text; return true end,
  read_file=function(path) if path:find("models") then return files[path] end; return codeApproved and "Other\n PlatformProbe # yes\n" or "# PlatformProbe" end}
local patches={mods_dir="mods",groups={}}
local early=0
authority=true
function patches.sync(allow)
  early=early+1
  assert(allow("PlatformProbe") and not allow("Other"),"only this mod may be applied early")
  for i,item in ipairs(patches.groups[1].items) do assert(item.replace==hex(i,SITES[i][1]),"the DLL bytes must be in place first") end
end
package.loaded["dctmk.patches"]=patches
local handlers,logs,warnings,toasts={},{},{},{}
DCT={mod={id="PlatformProbe",dir="mods/PlatformProbe"},has_authority=function() return authority end,
  patch_state=function() return {approved=codeApproved,groups={}} end,
  after=function(_,fn) fn() end,
  toast=function(text,kind) toasts[#toasts+1]={text,kind} end,
  on=function(n,f) handlers[n]=f end,
  log=function(f,...) logs[#logs+1]=f:format(...) end,warn=function(f,...) warnings[#warnings+1]=f:format(...) end,
  dll=function(file)
    assert(file=="platform.dll")
    if dllReason then return nil,dllReason end
    return {call=function(name,text)
      calls[#calls+1]={name,text}
      if name=="ai_bind" then return bindAnswer end
      if name=="ai_state" then return answer end
      return ""
    end}
  end}
local function load()
  local items={}
  for i,site in ipairs(SITES) do
    local bytes=hex(0x90,site[1])
    items[i]={offset=site[2],find=(hex(0xCC,site[2]).." "..bytes.." CC"):gsub("^ ",""),expect=bytes,replace=bytes}
  end
  patches.groups={{mod="PlatformProbe",file="production.json",state="loaded",items=items}}
  package.loaded.bridge=nil
  local b=require("bridge")
  handlers.mods_loaded()
  return b,patches.groups[1]
end
local function inert(group) for _,i in ipairs(group.items) do if i.replace~=i.expect then return false end end return true end
local function apply(group)
  group.state="active"
  for _,i in ipairs(group.items) do i.active=true end
end

-- The player learns in the game why the mod is off, and what saving would do.
local function warned(text)
  toasts={}
  handlers.game_ready()
  return #toasts==1 and toasts[1][2]=="warning" and toasts[1][1]:find(text,1,true)
    and toasts[1][1]:find("Saving now turns AI Platform racks into Projects racks",1,true)
end
local b,g=load()
assert(inert(g) and not b.active() and b.message:find("Enable code changes"))
assert(warned("not approved in the launcher"))
codeApproved=true
b,g=load()
assert(inert(g) and b.message:find("platform.dll not loaded",1,true))
assert(warned("platform.dll did not load"))
apply(g)
assert(not b.active(),"stock bytes without the loaded DLL must not count as active")
dllReason="missing"
b,g=load()
assert(inert(g) and b.message:find("missing"))
dllReason,bindAnswer=nil,nil
b,g=load()
assert(inert(g) and b.message:find("Unsupported executable") and not b.active())
assert(warned("this version of the game is not supported yet"))
authority=false
toasts={}; handlers.game_ready()
assert(#toasts==1 and not toasts[1][1]:find("Saving now",1,true),"a guest's saves do not hold the racks")
authority=true
bindAnswer="90\n90\n"
b,g=load()
assert(inert(g) and b.message:find("Unexpected"))

assert(early==0,"nothing may be applied without code approval and a working DLL")
bindAnswer=bound()
warnings={}
b,g=load()
assert(early==1)
assert(g.items[1].replace==hex(1,25) and g.items[2].replace==hex(2,62) and g.items[8].replace==hex(8,1) and not b.active())
apply(g)
assert(not b.active() and not b.active() and #warnings==1 and b.message:find("mismatch"))
answer="1 12.500"
clock=clock+2
calls={}
assert(b.active() and b.active())
assert(b.output()==12.5 and b.output()==12.5 and #calls==1,"one DLL call must serve repeated reads")
toasts={}; handlers.game_ready()
assert(#toasts==0 and b.warning()==nil,"no warning while the mod works")
clock=clock+2
b.output()
assert(#calls==2)
-- Every playthrough keeps its own model. The best one needs no entry.
assert(b.restoreModel("1 5 0.5")==-1 and calls[3][1]=="ai_model" and calls[3][2]=="-1")
b.setModel("1 5 0.5",0); b.setModel("1 7 0.25",2)
assert(b.restoreModel("1 5 0.5")==0 and b.restoreModel("1 7 0.25")==2 and calls[#calls][2]=="2")
b.setModel("1 5 0.5",-1)
assert(b.restoreModel("1 5 0.5")==-1 and files["mods/_PlatformProbe_models.txt"]=="1 7 0.25\t2\n")
-- A guest has the same code changes, but the host decides about the model.
authority=false
assert(b.active() and not b.host())
assert(not pcall(b.setModel,"1 7 0.25",0) and files["mods/_PlatformProbe_models.txt"]=="1 7 0.25\t2\n")
b.followModel(2)
assert(calls[#calls][1]=="ai_model" and calls[#calls][2]=="2")
authority=true
assert(b.host())
g.items[8].active=false
assert(not b.active())
os.time=realTime
print("Approval, inert patches, live check and DLL call cache checks passed.")
