echo "=== round51 download CMake 3.31.6 universal2 wheel ==="
timeout 240 sudo -n /var/jb/bin/bash /var/jb/usr/macOS/bin/run_bash.sh -c '
mkdir -p /private/tmp/cmake-wheel-20261225
cd /private/var/root/Desktop/llm-tools
venv/bin/pip download --only-binary=:all: --no-deps --platform macosx_10_10_universal2 --python-version 3.13 --implementation cp --abi cp313 -d /private/tmp/cmake-wheel-20261225 cmake==3.31.6 --trusted-host pypi.org --trusted-host files.pythonhosted.org 2>&1 | tail -12
ls -l /private/tmp/cmake-wheel-20261225
' 2>&1
echo host_rc=$?
echo '=== done ==='
