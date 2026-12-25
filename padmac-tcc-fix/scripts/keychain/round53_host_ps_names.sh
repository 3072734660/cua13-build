echo "=== round53 host ps comm names ==="
ps -A -o pid=,comm= 2>/dev/null | grep -Ei 'Dock|WindowServer|Finder|SpringBoard|SystemUIServer|loginwindow|securityd|DSH|macpad' | head -30
echo '--- count all ---'; ps -A -o pid=,comm= 2>/dev/null | wc -l
echo '--- first 15 pids ---'; ps -A -o pid=,comm= 2>/dev/null | head -15
echo '=== done ==='
