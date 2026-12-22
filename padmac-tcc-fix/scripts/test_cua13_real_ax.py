import base64
import json
import socket
import sys

key = sys.argv[1]
path = "/private/tmp/dsh-cua-0/" + key + ".sock"
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(90)
s.connect(path)
buf = b""


def next_line():
    global buf
    while b"\n" not in buf:
        chunk = s.recv(65536)
        if not chunk:
            raise EOFError("socket closed")
        buf += chunk
    line, _, buf = buf.partition(b"\n")
    return line


hello = {
    "type": "hello", "protocol": 1, "runtimeKey": key,
    "config": {
        "maxRequestBytes": 1048576, "maxResponseBytes": 33554432,
        "axTimeoutMs": 30000, "textEventIntervalMs": 0.25,
        "maxClickHoldMs": 5000, "screenshotTimeoutMs": 5000,
        "timeoutMs": 30000, "graceMs": 3000, "recentActivityWindowMs": 30000,
    },
}
s.sendall((json.dumps(hello) + "\n").encode())
print("READY", next_line().decode("utf-8", "replace")[:300])


def request(method, params, req_id):
    frame = {"id": req_id, "method": method, "params": params}
    s.sendall((json.dumps(frame) + "\n").encode())
    while True:
        line = next_line()
        try:
            value = json.loads(line)
        except Exception:
            print("RAW", line[:500])
            continue
        if value.get("type") == "diagnostic":
            print("DIAGNOSTIC", json.dumps(value, ensure_ascii=False)[:500])
            continue
        if value.get("id") == req_id:
            sval = json.dumps(value, ensure_ascii=False)
            print("REPLY", method, sval[:1500])
            return value
        print("OTHER", line[:500])


caps = request("getCapabilities", {}, "p-caps")
apps = request("listApps", {}, "p-apps")
sel = None
for a in (apps.get("result") or []):
    if isinstance(a, dict) and (a.get("bundleId") == "com.apple.systempreferences" or "Settings" in str(a.get("name", ""))):
        sel = a.get("bundleId") or a.get("id")
        print("SELECTED_APP", json.dumps(a, ensure_ascii=False)[:500])
        break
if not sel:
    print("NO SYSTEM SETTINGS APP; exiting")
    s.close()
    sys.exit(1)

app = request("getApp", {"selector": sel}, "p-app")
handle = (app.get("result") or {}).get("appHandle")
print("APP_HANDLE", handle)
if not handle:
    print("NO HANDLE; exiting")
    s.close()
    sys.exit(1)

wins = request("listWindows", {"appHandle": handle}, "p-wins")
wlist = wins.get("result") or []
print("WINDOW_COUNT", len(wlist) if isinstance(wlist, list) else type(wlist))
if wlist:
    print("WINDOW_SAMPLE", json.dumps(wlist[0], ensure_ascii=False)[:1000])

target_window = wlist[0]
for candidate in wlist:
    if candidate.get("title") == "Accessibility":
        target_window = candidate
        break
wid = target_window.get("windowId")
print("TARGET_WINDOW", json.dumps(target_window, ensure_ascii=False)[:600])
state = request("getState", {"appHandle": handle, "windowId": str(wid),
                             "maxElements": 1000, "maxDepth": 100}, "p-state")
r = state.get("result") or {}
tree = r.get("tree", "")
print("TREE_LEN", len(tree), "ELEMENTS", len(r.get("elements") or []))
print("TREE_PREVIEW", tree[:2000].replace("\n", "\\n"))
print("STATE_WINDOWS", json.dumps(r.get("windows"), ensure_ascii=False)[:1000])
open("/private/tmp/cua13/cua_real_ax_state.json", "w").write(json.dumps(state, ensure_ascii=False))

print("WINDOW_ID", wid)
if wid is not None:
    shot = request("screenshot", {"appHandle": handle, "windowId": str(wid)}, "p-shot")
    res = shot.get("result") or {}
    print("SHOT_KEYS", list(res)[:20])
    meta = {k: v for k, v in res.items() if k != "data"}
    print("SHOT_META", json.dumps(meta, ensure_ascii=False)[:1200])
    if "data" in res:
        png = base64.b64decode(res["data"])
        open("/private/tmp/cua13/cua_real_ax_shot.png", "wb").write(png)
        print("SHOT_BYTES", len(png))

s.close()
print("CLOSED")
