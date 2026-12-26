local C=require(script.Parent.Config)
local S={list={},wall={WallRunLeft=true,WallRunRight=true,WallSlide=true},climb={Vault=true,Mantle=true}}
local function add(names,priority,duration,kind,interrupt)
 for key in string.gmatch(names,"%w+") do
  local to={}
  for name in string.gmatch(interrupt or "","%w+") do to[name]=true end
  S.list[key]={priority=priority,time=duration,kind=kind,to=to}
 end
end
add("Idle Walk Sprint",1,nil,"ground")
add("Jump Fall",2,nil,"air","Landing Roll")
add("Landing",3,C.Land.Heavy,"ground","Jump Slide Dash Vault")
add("Slide",4,C.Slide.Time,"ground","Jump Fall")
add("Dash",5,C.Dash.Time,"ground","Jump Slide Vault Fall")
add("AirDash",6,C.Dash.AirTime,"air","WallRunLeft WallRunRight WallJump Mantle Roll Landing")
add("WallRunLeft WallRunRight",5,C.Wall.Time,"wall","WallJump AirDash Mantle Landing Roll")
add("WallSlide",4,C.Wall.Slide,"wall","WallJump AirDash Mantle Landing Roll")
add("WallJump",7,C.Wall.Detach,"air","AirDash Landing Roll Mantle")
add("Vault",8,.4,"climb")
add("Mantle",8,C.Climb.Time,"climb")
add("Roll",8,C.Land.Roll,"ground","Fall")
add("Stunned",10,nil,"locked")
function S.can(from,to,expired)
 local a,b=S.list[from],S.list[to]
 if not a or not b then return false end
 if from==to or expired or to=="Stunned" then return true end
 if a.time or from=="Stunned" then return a.to[to]==true end
 return b.priority>=a.priority or a.kind=="air" and b.kind=="ground"
end
return S
