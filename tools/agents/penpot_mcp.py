#!/usr/bin/env python3
"""Call the local Penpot MCP server over streamable HTTP when the session's MCP client is not connected
(2026-11-19: Claude's Penpot MCP failed at session start because Penpot was closed).
    python3 tools/agents/penpot_mcp.py list
    python3 tools/agents/penpot_mcp.py call TOOL '{"arg": 1}' [OUT.png]   (image results are saved to OUT.png)
The server URL (with its token) is read from ~/.claude.json mcpServers.<server> — never printed.
Other servers: MCP_SERVER=blender python3 tools/agents/penpot_mcp.py list   (Blender Lab MCP, 2026-11-22)."""
import json, os, sys, urllib.request

URL = json.load(open(os.path.expanduser("~/.claude.json")))["mcpServers"][os.environ.get("MCP_SERVER", "penpot")]["url"]
HDR = {"Content-Type": "application/json", "Accept": "application/json, text/event-stream"}


def post(body, sid=None):
    h = dict(HDR)
    if sid: h["Mcp-Session-Id"] = sid
    req = urllib.request.Request(URL, data=json.dumps(body).encode(), headers=h)
    r = urllib.request.urlopen(req, timeout=300)
    sid = r.headers.get("Mcp-Session-Id", sid)
    raw = r.read().decode()
    data = None
    for line in raw.splitlines():
        if line.startswith("data:"):
            data = json.loads(line[5:].strip())
    if data is None and raw.strip().startswith("{"):
        data = json.loads(raw)
    return data, sid


def session():
    res, sid = post({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-03-26",
        "capabilities": {}, "clientInfo": {"name": "claude-bash", "version": "1"}}})
    post({"jsonrpc": "2.0", "method": "notifications/initialized"}, sid)
    return sid


if __name__ == "__main__":
    sid = session()
    if sys.argv[1] == "js":                      # run a JavaScript file through execute_code
        sys.argv = [sys.argv[0], "call", "execute_code", json.dumps({"code": open(sys.argv[2]).read()})] + sys.argv[3:]
    if sys.argv[1] == "list":
        res, _ = post({"jsonrpc": "2.0", "id": 2, "method": "tools/list"}, sid)
        for t in res["result"]["tools"]:
            print(t["name"], "-", t.get("description", "")[:90].replace("\n", " "))
    else:
        args = json.loads(sys.argv[3]) if len(sys.argv) > 3 else {}
        res, _ = post({"jsonrpc": "2.0", "id": 3, "method": "tools/call", "params": {"name": sys.argv[2], "arguments": args}}, sid)
        out = res.get("result", res)
        save = sys.argv[4] if len(sys.argv) > 4 else ""
        for c in out.get("content", []) if isinstance(out, dict) else []:
            if isinstance(c, dict) and c.get("type") == "image" and save:
                import base64
                open(save, "wb").write(base64.b64decode(c["data"]))
                print("saved", save)
            else:
                print(c.get("text", c) if isinstance(c, dict) else c)
        if not isinstance(out, dict) or "content" not in out:
            print(json.dumps(out)[:4000])
