import json
import socket
import sys

key = sys.argv[1]
path = "/private/tmp/dsh-cua-0/" + key + ".sock"
print("SOCKET", path)
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(60)
s.connect(path)
buf = b""


def next_line():
    global buf
    while b"\n" not in buf:
        chunk = s.recv(65536)
        if not chunk:
            raise EOFError("socket closed while waiting for a line")
        buf += chunk
    line, _, buf = buf.partition(b"\n")
    return line


hello = {
    "type": "hello",
    "protocol": 1,
    "runtimeKey": key,
    "config": {
        "maxRequestBytes": 1048576,
        "maxResponseBytes": 33554432,
        "axTimeoutMs": 30000,
        "textEventIntervalMs": 0.25,
        "maxClickHoldMs": 5000,
        "screenshotTimeoutMs": 5000,
        "timeoutMs": 30000,
        "graceMs": 3000,
        "recentActivityWindowMs": 30000,
    },
}
s.sendall((json.dumps(hello) + "\n").encode())
print("READY", next_line().decode("utf-8", "replace"))


def request(method, req_id):
    frame = {"id": req_id, "method": method, "params": {}}
    s.sendall((json.dumps(frame) + "\n").encode())
    while True:
        line = next_line()
        try:
            value = json.loads(line)
        except Exception:
            print("RAW", line[:2000])
            continue
        if value.get("type") == "diagnostic":
            print("DIAGNOSTIC", json.dumps(value, ensure_ascii=False)[:1000])
            continue
        if value.get("id") == req_id:
            print("REPLY " + method, json.dumps(value, ensure_ascii=False)[:4000])
            return value
        print("OTHER", line[:1000])


request("getCapabilities", "manual-getcaps-1")
request("listApps", "manual-listapps-1")
s.close()
print("CLOSED")
