local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt")
local S=require(R.Shared.MovementStates)
local SM={}
function SM.change(m,key,v,exit)
 local f=m.f
 v=v or 0
 if f.state==key and f.variant==v then return false end
 if not S.can(f.state,key,exit) then return false end
 if m.mods.blocked[key] and key~="Fall" and key~="Idle" and key~="Stunned" then return false end
 f.prev=f.state f.state=key f.variant=v f.age=0
 if #m.recent==4 then table.remove(m.recent,1) end
 table.insert(m.recent,key)
 local kind=S.list[key].kind
 if kind=="wall" or kind=="climb" or key=="Jump" or key=="WallJump" or key=="Dash" or key=="Slide" or key=="AirDash" or key=="Roll" then
  m.combo=(m.now<m.comboUntil and m.combo or 0)+1 m.comboUntil=m.now+1.9
 end
 m.seq+=1
 R.Remotes.Motion:FireServer(m.char,key,v,m.seq)
 m.event(key,v)
 return true
end
return SM
