echo "=== round71b after smoke: check JIT auth transient and dscl state ==="
uptime
ps -A -o pid=,etime=,command= | grep -E '/usr/libexec/opendirectoryd|/usr/libexec/diskarbitrationd|Support/mds|mds_stores|com.macwsguide.macos-locationd' | grep -v grep | head -15
sudo -n launchctl list 2>&1 | grep -Ei 'macwsguide.macos|opendirectory' | head -20
echo '--- run_bash simple commands (no pipe to wc) ---'
timeout 25 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
dscl . -list /Users >/private/tmp/r71b_users.txt 2>/private/tmp/r71b_users.err; echo dscl_rc=$?
/private/var/root/Desktop/llm-tools/venv/bin/python -c "print(\"users_lines\", len(open(\"/private/tmp/r71b_users.txt\").read().splitlines()))"
/usr/bin/perl -e "print 42" 2>/private/tmp/r71b_perl.err; echo; echo perl_rc=$?
/usr/bin/ruby -e "print 42" 2>/private/tmp/r71b_ruby.err; echo; echo ruby_rc=$?
/usr/bin/wc -l /private/tmp/r71b_users.txt 2>/private/tmp/r71b_wc.err; echo wc_rc=$?
' 2>&1
echo host_rc=$?
echo '--- small stderr sizes/content ---'
timeout 10 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c 'wc -c /private/tmp/r71b_perl.err /private/tmp/r71b_ruby.err /private/tmp/r71b_wc.err 2>/dev/null; tail -3 /private/tmp/r71b_perl.err 2>/dev/null' 2>&1 | tail -8
echo '=== done ==='
