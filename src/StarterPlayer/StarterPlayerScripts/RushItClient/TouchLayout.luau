local Layout={}
local keys={"jump","dash","slide"}
-- O quadrante superior esquerdo da grade 2 x 2 é reservado para expansão.
function Layout.solve(w,h,settings,drag,where)
 local edge=math.clamp(math.min(w,h)*.045,7,24)
 local left,top=w*.505+edge,math.clamp(h*.14,44,69)
 local width,height=w-edge-left,h-edge-top
 local gap=math.clamp(h*.025,5,14)
 local unit=math.max(12,math.min(122,math.min(h,w*.62)*.232*settings.size,(math.min(width,height)-gap)/2.5))
 local cell=math.min(unit*1.25,(math.min(width,height)-gap)/2)
 local dx,dy=math.min(width-2*cell-gap,edge*.5),math.min(height-2*cell-gap,edge*.5)
 local x,y=w-edge-dx-cell/2,h-edge-dy-cell/2
 local step=cell+gap
 local defaults={jump=Vector2.new(x,y),dash=Vector2.new(x,y-step),slide=Vector2.new(x-step,y)}
 local limits={}
 for _,key in ipairs(keys) do
  local r=unit*(key=="jump" and 1 or .83)*settings[key.."Size"]*.5
  limits[key]=math.min(cell*.5,math.max(math.min(23,cell*.5),r))
 end
 local reserved={pos=Vector2.new(x-step,y-step),r=cell*.41}
 local function valid(list)
  for i,k in ipairs(keys) do
   local n=list[k]
   if (n.pos-reserved.pos).Magnitude<n.r+reserved.r+gap*.5 then return false end
   for j=1,i-1 do
    local other=list[keys[j]]
    if (n.pos-other.pos).Magnitude<n.r+other.r+gap*.75 then return false end
   end
  end
  return true
 end
 local function clampPoint(pos,r)
  return Vector2.new(math.clamp(pos.X,left+r,w-edge-r),math.clamp(pos.Y,top+r,h-edge-r))
 end
 local layout={}
 for _,k in ipairs(keys) do
  local r=limits[k]
  local px,py=settings[k.."X"],settings[k.."Y"]
  local v=px>0 and py>0 and Vector2.new(px*w,py*h) or defaults[k]
  layout[k]={pos=clampPoint(v,r),r=r}
 end
 if not valid(layout) then
  for k,entry in pairs(layout) do entry.pos=defaults[k] end
 end
 if drag then
  local old=layout[drag].pos
  layout[drag].pos=clampPoint(where,layout[drag].r)
  if not valid(layout) then layout[drag].pos=old end
 end
 return layout
end
return Layout
