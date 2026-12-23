echo "=== SEARCH PERL/RUBY ALTERNATES ==="
sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'echo ---top---
ls -ld /opt /Applications /Library/Developer/CommandLineTools 2>&1
echo ---find---
find /usr /Library/Developer /Applications /Library/Frameworks -maxdepth 5 \( -iname "perl*" -o -iname "ruby*" -o -iname "libperl*" \) 2>/dev/null | head -80
echo ---main perl/ruby sizes---
ls -l /usr/bin/perl /usr/bin/perl5.30 /usr/bin/ruby /usr/bin/ruby2.6 2>&1
echo ---archs---
file /usr/bin/perl /usr/bin/perl5.30 /usr/bin/ruby /usr/bin/ruby2.6 /usr/lib/libperl.dylib /System/Library/Perl/5.30/darwin-thread-multi-2level/CORE/libperl.dylib 2>&1 | head -30' 2>&1
echo "[search rc=$?]"
