local D={kinds={Speed=true,Block=true,Stun=true,Knockdown=true,Immune=true,Impulse=true,Interrupt=true}}
function D.resolve(list,now)
 local out={speed=1,blocked={},immune=-1,lock=-1,knock=false}
 for _,m in pairs(list) do
  if m.ends>now and m.kind=="Immune" then out.immune=math.max(out.immune,m.priority) end
 end
 local tier=-1
 for _,m in pairs(list) do
  if m.ends>now and (not m.harmful or m.priority>out.immune) then
   local p=m.priority
   if m.kind=="Speed" and p>=tier then
    if p>tier then out.speed=1 tier=p end
    out.speed*=m.value
   elseif m.kind=="Block" then out.blocked[m.value]=true
   elseif m.kind=="Stun" or m.kind=="Knockdown" then
    if p>out.lock or (p==out.lock and m.kind=="Knockdown") then
     out.lock=p out.knock=m.kind=="Knockdown"
    end
   end
  end
 end
 out.speed=math.clamp(out.speed,.25,1.65)
 return out
end
return D
