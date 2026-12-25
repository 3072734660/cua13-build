echo "=== round51 stage built MLX CPU package and inspect its signatures ==="
timeout 60 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
set -e
cd /private/var/root/Desktop/llm-tools
rm -rf mlxlib_cpu
mkdir mlxlib_cpu
cp -a mlx-src-0.29.3/build/lib.macosx-10.13-universal2-cpython-313/mlx mlxlib_cpu/mlx
echo copied; find mlxlib_cpu -maxdepth 2 -type f | wc -l
ls -l mlxlib_cpu/mlx/core.cpython-313-darwin.so mlxlib_cpu/mlx/lib/libmlx.dylib
echo --- codesign state before trust ---
for f in mlxlib_cpu/mlx/core.cpython-313-darwin.so mlxlib_cpu/mlx/lib/libmlx.dylib; do codesign -dv "$f" 2>&1 | head -8; done
echo --- linked libs ---
otool -L mlxlib_cpu/mlx/core.cpython-313-darwin.so 2>&1 | head -12
' 2>&1
echo stage_rc=$?
echo '--- host ldid candidate hashes ---'
for n in mlx/core.cpython-313-darwin.so mlx/lib/libmlx.dylib; do echo -n "$n "; sudo -n /var/jb/usr/bin/ldid -h "/var/mnt/rootfs/private/var/root/Desktop/llm-tools/mlxlib_cpu/$n" 2>&1 | grep -E 'CDHash=' | head -1; done
echo '=== done ==='
