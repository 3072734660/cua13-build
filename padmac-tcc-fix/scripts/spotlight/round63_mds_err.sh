echo "=== round63 existing mds wrapper stderr from round57 crash loop ==="
sudo -n ls -lh /var/jb/var/mobile/macos-mds.err /var/jb/var/mobile/macos-mds.out /var/jb/var/mobile/macos-mds-index.err /var/jb/var/mobile/macos-mds-index.out 2>&1 | head -10
echo '--- mds err tail ---'
sudo -n tail -40 /var/jb/var/mobile/macos-mds.err 2>&1 | cut -c1-500
echo '--- mds out tail ---'
sudo -n tail -20 /var/jb/var/mobile/macos-mds.out 2>&1 | cut -c1-500
