local C=require(script.Parent.Config)
local S={list={},wall={WallRunLeft=true,WallRunRight=true,WallSlide=true},climb={Vault=true,Mantle=true}}
local gait="Idle Walk Sprint"
local ground="Vault Jump Slide Dash"
local contacts="Mantle WallJump WallRunLeft WallRunRight WallSlide"
local land="Landing Roll"
local function set(names)
 local result={}
 for key in string.gmatch(names,"%w+") do result[key]=true end
 return result
end
-- As saídas por término ou perda de contato têm uma coluna própria.
local function row(names,priority,time,kind,cancel,finish)
 local rule={priority=priority,time=time,kind=kind,to=set(cancel),finish=set(finish)}
 for name in pairs(set(names)) do S.list[name]=rule end
end
row(gait,1,nil,"ground",gait.." "..ground.." Fall",gait.." Fall")
row("Landing",2,C.Land.Heavy,"ground",ground.." Fall",gait.." Fall")
row("Slide",3,C.Slide.Time,"ground","Jump Fall",gait.." Fall")
row("Dash",4,C.Dash.Time,"ground","Jump Slide Vault Fall",gait.." Fall")
row("Jump",5,nil,"air","Fall AirDash "..contacts.." "..land,gait.." Fall")
row("Fall",1,nil,"air","Jump AirDash "..contacts.." "..land,gait.." Fall")
row("AirDash",4,C.Dash.AirTime,"air",contacts.." "..land,gait.." Fall")
row("WallRunLeft WallRunRight",3,C.Wall.Time,"wall","WallJump AirDash Mantle "..land,gait.." Fall")
row("WallSlide",3,C.Wall.Slide,"wall","WallJump AirDash Mantle "..land,gait.." Fall")
row("WallJump",6,C.Wall.Detach,"air","AirDash Mantle "..land,gait.." Fall")
row("Vault",7,C.Climb.MaxTime,"climb","",gait.." Fall")
row("Mantle",7,C.Climb.Time,"climb","",gait.." Fall")
row("Roll",8,C.Land.Roll,"ground","Fall",gait.." Fall")
row("Stunned",10,nil,"locked","",gait.." Fall")
function S.can(from,to,finished)
 local a,b=S.list[from],S.list[to]
 if not a or not b then return false end
 if to=="Stunned" then return true end
 if from==to then return a.kind=="ground" and a.priority==1 end
 return a.to[to]==true or (finished==true and a.finish[to]==true)
end
function S.gait(m)
 if m.vel.Magnitude<.8 or m.mods.blocked.Walk then return "Idle" end
 return m.sprint and not m.low and not m.mods.blocked.Sprint and "Sprint" or "Walk"
end
function S.landing(v)
 local c=C.Land
 return v>=c.Hard and c.Heavy or (v>=c.Mid and c.Medium or c.Light)
end
return S
