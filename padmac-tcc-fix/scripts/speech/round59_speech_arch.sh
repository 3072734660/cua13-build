echo "=== round59 speech bundle architectures / hashes on host rootfs ==="
for f in \
 '/var/mnt/rootfs/usr/bin/say' \
 /var/mnt/rootfs/System/Library/TTSPlugins/*/Contents/MacOS/* \
 '/var/mnt/rootfs/System/Library/AccessibilityBundles/AXSpeechImplementation.bundle/AXSpeechImplementation' \
 '/var/mnt/rootfs/System/Library/Speech/Synthesizers/MacinTalk.SpeechSynthesizer/Contents/MacOS/MacinTalk'; do
  [ -e "$f" ] || continue
  sudo -n file "$f" 2>&1 | sed 's#/var/mnt/rootfs##' | cut -c1-300
  sudo -n /var/jb/usr/bin/ldid -h "$f" 2>/dev/null | grep '^CDHash=' | head -4
done
echo '--- speech bundle dir names ---'
sudo -n ls -ld /var/mnt/rootfs/System/Library/TTSPlugins/* 2>&1 | head -15
sudo -n find /var/mnt/rootfs/System/Library/TTSPlugins -maxdepth 4 -type f 2>/dev/null | head -30
