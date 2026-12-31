from pathlib import Path
import subprocess
source=Path('src/server/Persistence.luau').read_text().replace('require(script.Parent.Inventory)','require("../src/server/Inventory")')
mock="""
local memory,fail,ids={},false,0
local db={}
function db:UpdateAsync(k,f)
 if fail then error("network") end
 local result=f(memory[k] and table.clone(memory[k]))
 if result then memory[k]=result end
 return result
end
local game={}
function game:GetService(name)
 return {
 GenerateGUID=function() ids+=1 return tostring(ids) end,
 GetDataStore=function() return db end,
 IsStudio=function() return false end
 }
end
local task={wait=function()end}
local warn=print
local function store()
"""
cases="""
end
local P=store()
local a=P.open(15)
assert(a and not P.open(15))
a.data.coins=27
a.data.records["3"]=1.42
a.data.bag={{id=1,kind=3,kg=1.42}}
assert(P.save(a,true))
local b=P.open(15)
assert(b.token~=a.token and b.data.coins==27 and b.data.records["3"]==1.42 and #b.data.bag==1)
fail=true
assert(not P.save(b,false))
assert(not P.open(23))
fail=false
assert(P.save(b,false))
memory["angler/15"].expiry=os.time()-1
local c=P.open(15)
assert(c and not P.save(b,false) and b.lost)
assert(P.save(c,true))
print("persistence mock passed: contention, reconnect, failed write, retry, expired lock, stale session")
"""
f=Path("tests/_persistence.luau")
try:
 f.write_text(mock+source+cases)
 subprocess.run(["luau",str(f)],check=True)
finally:
 f.unlink(missing_ok=True)
