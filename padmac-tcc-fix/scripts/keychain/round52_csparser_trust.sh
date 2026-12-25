echo "=== round52 ldid csparser hashes and add to trustcache ==="
sudo -n /var/jb/usr/bin/ldid -h '/var/mnt/rootfs/System/Library/Frameworks/Security.framework/Versions/A/PlugIns/csparser.bundle/Contents/MacOS/csparser' 2>&1 | head -20
for h in 6d6f72d8ec47453066d8a577f841cc0a912130b9 982017ebe53dc643b351caac95a2bca94ce6ee2d; do echo "--- add $h"; sudo -n /var/jb/usr/bin/jbctl trustcache add "$h" 2>&1; echo rc=$?; done
echo '--- retest arm64e SecRequirement ---'
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '/private/tmp/round52_sec_req_test_e 2>&1; echo run_rc=$?' 2>&1
echo host_rc=$?
echo '=== done ==='
