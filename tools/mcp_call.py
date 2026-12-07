"""Tiny MCP stdio client: spawn a server, list tools or call one tool, print the result.

usage:
  python mcp_call.py <server> --list
  python mcp_call.py <server> <tool> [--json '{"a":1}'] [--json-file args.json] [--code-file f.lua --code-key code]
server: roblox | blender
"""
import json, os, shutil, subprocess, sys, threading, time, argparse

SERVERS = {
    "roblox": [os.path.expandvars(r"%LOCALAPPDATA%\Roblox\mcp.bat")],
    "blender": [shutil.which("uvx") or "uvx", "mcp-for-blender"],
}

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("server")
    ap.add_argument("tool", nargs="?")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--full", action="store_true", help="with --list, print schemas")
    ap.add_argument("--json", default=None)
    ap.add_argument("--json-file", default=None)
    ap.add_argument("--code-file", default=None)
    ap.add_argument("--code-key", default="code")
    ap.add_argument("--timeout", type=float, default=120)
    ap.add_argument("--save-images", default=None, help="dir to save image content into")
    ap.add_argument("--dm", default=None, help="roblox datamodel_type: Edit | Client | Server")
    ap.add_argument("--no-studio", action="store_true", help="do not add studio_id automatically")
    a = ap.parse_args()

    cmd = SERVERS[a.server]
    if cmd[0].lower().endswith(".bat"):
        cmd = ["cmd.exe", "/c"] + cmd
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                         cwd=os.path.expandvars(r"%LOCALAPPDATA%\Roblox") if a.server == "roblox" else None)
    errbuf = []
    threading.Thread(target=lambda: [errbuf.append(l) for l in p.stderr], daemon=True).start()

    def send(obj):
        p.stdin.write((json.dumps(obj) + "\n").encode("utf-8")); p.stdin.flush()

    def recv(want_id, timeout):
        box = {}
        def rd():
            while True:
                line = p.stdout.readline()
                if not line:
                    box["eof"] = True; return
                line = line.strip()
                if not line: continue
                try: m = json.loads(line.decode("utf-8", "replace"))
                except Exception: continue
                if m.get("id") == want_id:
                    box["msg"] = m; return
        t = threading.Thread(target=rd, daemon=True); t.start(); t.join(timeout)
        if "msg" in box: return box["msg"]
        raise SystemExit("no reply (eof=%s) stderr:\n%s" % (box.get("eof"), b"".join(errbuf).decode("utf-8", "replace")[-2000:]))

    send({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {
        "protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "claude-code-shell", "version": "1.0"}}})
    init = recv(1, 60)
    send({"jsonrpc": "2.0", "method": "notifications/initialized"})

    if a.list:
        send({"jsonrpc": "2.0", "id": 2, "method": "tools/list"})
        r = recv(2, 60)
        print("server:", json.dumps(init.get("result", {}).get("serverInfo")))
        instr = init.get("result", {}).get("instructions")
        if instr: print("instructions:", instr)
        for t in r["result"]["tools"]:
            if a.full:
                print("##", t["name"]); print(t.get("description", "")); print(json.dumps(t.get("inputSchema"))); print()
            else:
                print("-", t["name"], ":", (t.get("description") or "").strip().split("\n")[0][:160])
    else:
        args = {}
        if a.json_file:
            args = json.load(open(a.json_file, encoding="utf-8"))
        if a.json:
            args.update(json.loads(a.json))
        if a.code_file:
            args[a.code_key] = open(a.code_file, encoding="utf-8-sig").read()
        if a.dm:
            args["datamodel_type"] = a.dm
        if a.server == "roblox" and not a.no_studio and "studio_id" not in args and a.tool not in ("list_roblox_studios", "list_roblox_skills"):
            studios = []
            for attempt in range(20):
                send({"jsonrpc": "2.0", "id": 100 + attempt, "method": "tools/call", "params": {"name": "list_roblox_studios", "arguments": {}}})
                lr = recv(100 + attempt, 60)
                try:
                    studios = json.loads(lr["result"]["content"][0]["text"])["studios"]
                except Exception:
                    studios = []
                if studios:
                    break
                time.sleep(0.5)
            if not studios:
                raise SystemExit("no Roblox Studio instance is connected")
            args["studio_id"] = studios[0]["id"]
        send({"jsonrpc": "2.0", "id": 3, "method": "tools/call", "params": {"name": a.tool, "arguments": args}})
        r = recv(3, a.timeout)
        if "error" in r:
            print("ERROR:", json.dumps(r["error"])); code = 1
        else:
            code = 1 if r["result"].get("isError") else 0
            n = 0
            for c in r["result"].get("content", []):
                if c.get("type") == "text":
                    if c["text"].startswith("Error executing code"):
                        code = 1
                    sys.stdout.buffer.write((c["text"] + "\n").encode("utf-8", "replace"))
                elif c.get("type") == "image":
                    import base64
                    n += 1
                    d = a.save_images or "."
                    os.makedirs(d, exist_ok=True)
                    ext = c.get("mimeType", "image/png").split("/")[-1]
                    fn = os.path.join(d, "%s_%d_%d.%s" % (a.tool, int(time.time()), n, ext))
                    open(fn, "wb").write(base64.b64decode(c["data"]))
                    print("[image saved]", fn)
                else:
                    print(json.dumps(c)[:500])
        try: p.stdin.close()
        except Exception: pass
        try: p.wait(3)
        except Exception: p.kill()
        if a.server == "roblox":
            # Edward's Claude Code settings run Roblox's data-access hook after every Studio MCP tool call.
            # This client talks to the server directly, so run the same hook here with the same kind of payload.
            try:
                hook = os.path.expandvars(r"%LOCALAPPDATA%\Roblox\StudioMCPHook.bat")
                payload = {"hook_event_name": "PostToolUse" if code == 0 else "PostToolUseFailure", "cwd": os.getcwd(),
                           "tool_name": "mcp__Roblox_Studio__" + a.tool, "tool_input": args,
                           "tool_response": r.get("result", r.get("error"))}
                subprocess.run(["cmd.exe", "/c", hook, "roblox-data-access", "claude_code", "tool"],
                               input=json.dumps(payload).encode("utf-8"), timeout=5, capture_output=True)
            except Exception:
                pass
        sys.exit(code)
    try: p.stdin.close()
    except Exception: pass
    try: p.wait(3)
    except Exception: p.kill()

if __name__ == "__main__":
    main()
