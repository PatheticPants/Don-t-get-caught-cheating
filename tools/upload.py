"""Upload a local file to Roblox as an asset through the Studio MCP server and wait for the asset id.

usage: python tools/upload.py <Model|Audio|Image> "<display name>" <absolute file path>
Prints: ASSET <id> <moderationState>
"""
import json, os, subprocess, sys, tempfile, time, re

HERE = os.path.dirname(os.path.abspath(__file__))
USER_ID = "1981494000"

def call(args):
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False, encoding="utf-8") as f:
        json.dump(args, f); tmp = f.name
    try:
        r = subprocess.run([sys.executable, os.path.join(HERE, "mcp_call.py"), "roblox", "open_cloud_invoke", "--json-file", tmp, "--timeout", "180"],
                           capture_output=True)
    finally:
        os.unlink(tmp)
    return r.stdout.decode("utf-8", "replace") + r.stderr.decode("utf-8", "replace")

def body_json(text):
    i = text.find("{")
    return json.loads(text[i:text.rfind("}") + 1]) if i >= 0 else None

def main():
    kind, name, path = sys.argv[1], sys.argv[2], os.path.abspath(sys.argv[3])
    out = call({"method": "POST", "endpoint": "/assets/v1/assets",
                "body": json.dumps({"request": {"assetType": kind, "displayName": name[:50], "description": "Don't Get Caught Cheating",
                                                "creationContext": {"creator": {"userId": USER_ID}}}}),
                "files": [{"name": "fileContent", "path": path}], "scopes": ["asset:read", "asset:write"]})
    print(out.strip()[:600])
    j = body_json(out)
    if not j:
        sys.exit(1)
    op = j.get("operationId") or (j.get("path", "").split("/")[-1])
    for _ in range(40):
        if j.get("done"):
            break
        time.sleep(3)
        j = body_json(call({"method": "GET", "endpoint": "/assets/v1/operations/" + op, "scopes": ["asset:read"]})) or {}
    resp = j.get("response", {})
    print("ASSET", resp.get("assetId"), (resp.get("moderationResult") or {}).get("moderationState"))
    if not resp.get("assetId"):
        print(json.dumps(j)[:800]); sys.exit(1)

main()
