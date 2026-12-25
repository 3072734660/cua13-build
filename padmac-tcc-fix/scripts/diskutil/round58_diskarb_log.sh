sudo -n ls -l /var/jb/var/mobile/*diskarb* /var/jb/var/mobile/*diskmanagementd* 2>&1 | head -10
sudo -n tail -20 /var/jb/var/mobile/macos-diskarbitrationd.err 2>&1 | cut -c1-350
