echo "=== round53 verify host launchctl bsexec status ==="
sudo -n /var/jb/usr/bin/launchctl help 2>&1 | grep -Ei 'bsexec|asuser|manager|bootout|bootstrap' | head -10
echo '--- bsexec via env capture ---'
timeout 10 sudo -n /var/jb/usr/bin/launchctl bsexec 6247 /usr/bin/id > /tmp/r53_bsexec.out 2>&1
rc=$?; echo rc=$rc; wc -c /tmp/r53_bsexec.out; head -5 /tmp/r53_bsexec.out
echo '--- asuser via env capture ---'
timeout 10 sudo -n /var/jb/usr/bin/launchctl asuser 501 /usr/bin/id > /tmp/r53_asuser.out 2>&1
rc2=$?; echo rc=$rc2; wc -c /tmp/r53_asuser.out; head -5 /tmp/r53_asuser.out
echo '=== done ==='
