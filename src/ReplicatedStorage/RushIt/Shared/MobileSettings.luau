-- Valores persistidos são exclusivamente preferências. A física fica em Config.
local Settings={}
Settings.limits={
 dead={.03,.18,.01,.065}, opacity={.35,1,.05,.83}, size={.8,1.3,.05,1},
 sensX={.35,2,.1,1},sensY={.35,2,.1,.85}, smooth={0,.10,.01,.02},
 shake={0,1,.25,.5},tilt={0,1,.25,.75},fov={0,1,.25,1},lines={0,1,.25,.75},
 quality={1,3,1,2},auto=true,haptic=true,
}
Settings.keys={"jump","dash","slide"}
for _,k in ipairs(Settings.keys) do
 Settings.limits[k.."X"]={0,1,.01,0}
 Settings.limits[k.."Y"]={0,1,.01,0}
 Settings.limits[k.."Size"]={.8,1.25,.05,1}
end
function Settings.clean(data)
 local safe={}
 if type(data)~="table" then data={} end
 for key,rule in pairs(Settings.limits) do
  local v=data[key]
  if type(rule)=="boolean" then
   if type(v)=="boolean" then safe[key]=v else safe[key]=rule end
  else
   if type(v)~="number" or v~=v or math.abs(v)==math.huge then v=rule[4] end
   safe[key]=math.clamp(v,rule[1],rule[2])
  end
 end
 safe.quality=math.floor(safe.quality+.5)
 return safe
end
-- O vetor já está no plano da câmera. Aceleração e limite seguem o mesmo perfil de PC.
function Settings.shape(raw,settings,manual,run)
 local power=math.clamp((raw.Magnitude-settings.dead)/(1-settings.dead),0,1)
 if power<=0 then return Vector2.zero,false end
 if not settings.auto then return raw.Unit*power,manual end
 if power<=.42 then return raw.Unit*(power/.42),false end
 local target
 if power<.76 then target=run.Walk+(run.Start-run.Walk)*(power-.42)/.34
 else target=run.Start+(run.Sprint-run.Start)*math.min(1,(power-.76)/.22) end
 return raw.Unit*(target/run.Sprint),true
end
return Settings
