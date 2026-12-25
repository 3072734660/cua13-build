echo "=== round52 csparser signature/deps/dlopen diagnostic ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
F=/System/Library/Frameworks/Security.framework/Versions/A/PlugIns/csparser.bundle/Contents/MacOS/csparser
echo --- codesign ---; codesign -dv "$F" 2>&1 | head -14
echo --- ldid ---; ldid -h "$F" 2>&1 | grep -E "CDHash=" | head -4
echo --- deps via dyld_info ---; dyld_info -dependents "$F" 2>&1 | head -30
echo --- dlopen via python ---
/private/var/root/Desktop/llm-tools/venv/bin/python -X faulthandler /private/tmp/round52_csparser_load.py 2>&1; echo py_rc=$?
' 2>&1
echo host_rc=$?
echo '--- host ldid hashes ---'
sudo -n /var/jb/usr/bin/ldid -h '/var/mnt/rootfs/System/Library/Frameworks/Security.framework/Versions/A/PlugIns/csparser.bundle/Contents/MacOS/csparser' 2>&1 | grep -E 'CDHash=' | head -8
echo '=== done ==='
