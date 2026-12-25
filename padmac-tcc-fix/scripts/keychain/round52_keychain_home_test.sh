echo "=== round52 keychain with explicit HOME and settings ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo HOME=$HOME; id
P=/Users/root/Library/Keychains/login.keychain-db
echo --- info default env ---; security show-keychain-info "$P" 2>&1; echo INFO_RC=$?
echo --- info HOME=/Users/root ---; HOME=/Users/root security show-keychain-info "$P" 2>&1; echo INFO_HOME_RC=$?
echo --- list HOME=/Users/root ---; HOME=/Users/root security list-keychains 2>&1; echo LIST_HOME_RC=$?
echo --- dump HOME=/Users/root ---; HOME=/Users/root security dump-keychain "$P" 2>&1 | head -30; echo DUMP_PIPE_RC=${PIPESTATUS[0]}
echo --- file info ---; file "$P" 2>&1; ls -l "$P"
echo --- SQLite quick check ---; /var/jb/usr/bin/sqlite3 "$P" ".tables" 2>&1 | head -5
' 2>&1
echo host_rc=$?
echo '=== done ==='
