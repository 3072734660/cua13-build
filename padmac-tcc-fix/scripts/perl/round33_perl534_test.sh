echo "=== PERL 5.34 TEST ==="
sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'ls -l /usr/bin/perl /usr/bin/perl5.34 /usr/bin/perl5.30 2>&1
file /usr/bin/perl5.34 2>&1 | head -6
echo ---perl534-version---
timeout_ok=0
perl5.34 -v 2>&1 | head -8; echo perl534_rc=$?
echo ---perl534-eval---
perl5.34 -e "print 1+1,\"\n\"" 2>&1; echo perl534_eval_rc=$?
echo ---libperl534---
ls -l /System/Library/Perl/5.34/darwin-thread-multi-2level/CORE/libperl.dylib 2>&1' 2>&1
echo "[outer rc=$?]"
