"""Run a disposable Open Cloud instance when task execution is available."""
import os, json, time, urllib.request, urllib.error
from pathlib import Path
host='https://apis.roblox.com/'
target="universes/10795145990/places/77891325947092"
def request(path,body=None,mime="application/json"):
    url=host+path
    req=urllib.request.Request(url, data=body, headers={'x-api-key':os.environ['ROBLOX_API_KEY'],'Content-Type':mime})
    with urllib.request.urlopen(req, timeout=45) as r:
        return json.load(r)
# Only the POST endpoint starts a task. A list request cannot determine permissions.
if os.environ.get("CHECK_CURRENT") == "true":
    path="cloud/v2/"+target+"/luau-execution-session-tasks"
    print("Verifying the current Place without uploading or publishing.")
else:
    saved=request('universes/v1/10795145990/places/77891325947092/versions?versionType=Saved',Path('ForgottenLake.rbxlx').read_bytes(),'application/xml')
    version=int(saved['versionNumber'])
    path='cloud/v2/'+target+f'/versions/{version}/luau-execution-session-tasks'
payload=json.dumps({'script':Path('tests/cloud.luau').read_text()}).encode()
try:
    job=request(path,payload)
except urllib.error.HTTPError as e:
    if e.code in (401,403,404):
        print('::warning::Optional Luau task not authorized, HTTP',e.code)
        raise SystemExit(0)
    raise
for _ in range(75):
    if job.get('state') in ('COMPLETE','COMPLETED','SUCCEEDED'):
        print("Cloud check",str(job.get('output',{}))[:260])
        break
    if job.get('state') in ('FAILED','CANCELLED','CANCELED','EXPIRED'):
        raise RuntimeError('Engine check failed: '+str(job.get("error",{}))[:320])
    time.sleep(3)
    assert job['path'].startswith(target+'/')
    job=request('cloud/v2/'+job['path'])
else:
    raise RuntimeError('Engine test did not finish')
