import os
import subprocess

exe = "/private/tmp/cua13/DSH Computer Use.app/Contents/MacOS/dsh-cua-native"
key = "44e18c03ad98bb9802dcef1777f620b2c3ab5b14e0538c030c6d5fbc8011be08"
args = [
    exe,
    "--serve",
    "--startup-id", "11111111-1111-4111-8111-111111111111",
    "--runtime-key", key,
    "--runtime-directory", "/private/tmp/dsh-cua-0",
    "--startup-timeout-ms", "20000",
]
log = open("/private/tmp/cua13/cua13_server.log", "ab")
p = subprocess.Popen(args, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT,
                     start_new_session=True, close_fds=True)
with open("/private/tmp/cua13/cua13_server.pid", "w") as f:
    f.write(str(p.pid))
print("spawned", p.pid)
