echo "=== round71c perl/ruby via default PATH (fixed entries) ==="
timeout 30 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
echo "perl_path=$(command -v perl)"; perl -e "print 42"; echo; echo perl_rc=$?
echo "ruby_path=$(command -v ruby)"; ruby -e "print 42"; echo; echo ruby_rc=$?
ruby -e "require \"stringio\"; print StringIO.new(\"xyz\").read"; echo; echo ruby_stringio_rc=$?
perl -MJSON::PP -e "print \"ok\"" 2>&1; echo; echo perl_json_rc=$?
' 2>&1
echo host_rc=$?
echo '=== done ==='
