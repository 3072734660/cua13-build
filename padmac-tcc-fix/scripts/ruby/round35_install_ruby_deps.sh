echo "=== INSTALL RUBY OPTIONAL DEPS INTO /opt/local ==="
PKGS="/var/mobile/zlib-1.4_0.darwin_22.arm64.tbz2 /var/mobile/libyaml-0.2.5_0.darwin_22.arm64.tbz2 /var/mobile/libffi-3.6.0_0.darwin_22.arm64.tbz2 /var/mobile/openssl3-3.6.5_1.darwin_22.arm64.tbz2"
echo "before:"
ls -ld /var/mnt/rootfs/opt/local/lib/libz.1.dylib /var/mnt/rootfs/opt/local/lib/libyaml-0.2.dylib /var/mnt/rootfs/opt/local/lib/libffi.8.dylib /var/mnt/rootfs/opt/local/libexec/openssl3/lib/libcrypto.3.dylib 2>&1 || true
: > /var/mobile/round35_dep_conflicts.txt
for pkg in $PKGS; do
  echo "--- $(basename "$pkg") ---"
  ls -l "$pkg"
  shasum -a 256 "$pkg"
  tar -tf "$pkg" | while IFS= read -r p; do
    case "$p" in
      ./opt/*)
        q="/var/mnt/rootfs/${p#./}"
        if [ -e "$q" ] || [ -L "$q" ]; then
          if [ ! -d "$q" ]; then echo "$p" >> /var/mobile/round35_dep_conflicts.txt; fi
        fi
        ;;
    esac
  done
done
echo "conflicts:"
wc -l /var/mobile/round35_dep_conflicts.txt
head -30 /var/mobile/round35_dep_conflicts.txt
if [ -s /var/mobile/round35_dep_conflicts.txt ]; then echo "CONFLICTS; abort before extract"; exit 1; fi
for pkg in $PKGS; do
  echo "extract $(basename "$pkg")"
  sudo -n tar -xpf "$pkg" -C /var/mnt/rootfs ./opt 2> "/var/mobile/$(basename "$pkg").err"
  echo "tar_rc=$? errlines=$(wc -l < "/var/mobile/$(basename "$pkg").err")"
done
echo "--- installed dylibs ---"
ls -l /var/mnt/rootfs/opt/local/lib/libz.1.dylib /var/mnt/rootfs/opt/local/lib/libyaml-0.2.dylib /var/mnt/rootfs/opt/local/lib/libffi.8.dylib /var/mnt/rootfs/opt/local/libexec/openssl3/lib/libcrypto.3.dylib /var/mnt/rootfs/opt/local/libexec/openssl3/lib/libssl.3.dylib
echo "--- sign ---"
timeout 240 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/sign_installed.sh /var/mnt/rootfs/opt/local > /var/mobile/round35_sign_deps.log 2>&1
echo "sign_rc=$?"
tail -8 /var/mobile/round35_sign_deps.log
echo "--- ruby optional extensions ---"
timeout 20 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c \
  'ruby -e "require \"openssl\"; require \"zlib\"; require \"psych\"; require \"fiddle\"; puts :all_ok; puts OpenSSL::OPENSSL_VERSION; puts Zlib::VERSION; puts Psych::VERSION; puts Fiddle::VERSION"' 2>&1
echo "[ruby optional rc=$?]"
