local M={}
function M.flat(v) return Vector3.new(v.X,0,v.Z) end
function M.dir(v,fallback) return v.Magnitude>1e-5 and v.Unit or fallback or Vector3.zero end
function M.limit(v,n) return v.Magnitude>n and v.Unit*n or v end
function M.alpha(k,dt) return 1-math.exp(-k*dt) end
function M.ease(x) x=math.clamp(x,0,1) return x*x*(3-2*x) end
function M.turn(v,w,k,dt)
 if w.Magnitude<.01 then return v end
 if v.Magnitude<.01 then return w end
 local angle=math.atan2(v:Cross(w).Y, v:Dot(w))
 return CFrame.Angles(0,angle*M.alpha(k,dt),0):VectorToWorldSpace(v)
end
function M.reject(v,n) return v-n*math.min(0,v:Dot(n)) end
function M.filters(char)
 local q,o=RaycastParams.new(),OverlapParams.new()
 for _,p in ipairs({q,o}) do
  p.FilterType=Enum.RaycastFilterType.Exclude
  p.FilterDescendantsInstances={char}
  p.CollisionGroup=require(script.Parent.Config).Group
  p.RespectCanCollide=true
 end
 o.MaxParts=1
 return q,o
end
function M.wall(r) return r and math.abs(r.Normal.Y)<.19 end
return M
