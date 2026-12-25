echo "=== round51 upload deps into MLX source tree dependencies ==="
timeout 40 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
set -e
D=/private/var/root/Desktop/llm-tools/mlx-deps
rm -rf "$D"
mkdir -p "$D/json" "$D/fmt"
tar -xJf /private/tmp/json-v3.11.3.tar.xz -C "$D/json" --strip-components=1
tar -xzf /private/tmp/fmt-10.2.1.tar.gz -C "$D/fmt" --strip-components=1
ls "$D/json/CMakeLists.txt" "$D/json/single_include/nlohmann/json.hpp" "$D/fmt/CMakeLists.txt" | sed "s/^/  /"
' 2>&1
echo deps_extract_rc=$?
echo '=== done ==='
