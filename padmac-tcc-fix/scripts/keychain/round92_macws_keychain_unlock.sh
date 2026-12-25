#!/bin/bash
# 2026-12-25: keep the chroot's local login keychain unlocked without a GUI
# login session.  The password is the documented local test password created
# for /Users/root/Library/Keychains/login.keychain-db; this file is root:wheel
# mode 0600.  It never prints the password.
PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
K=/Users/root/Library/Keychains/login.keychain-db
while true; do
    ok=0
    for attempt in 1 2 3 4 5; do
        security unlock-keychain -p macpad-local "$K" >/private/tmp/macws-keychain-unlock.try 2>&1
        rc=$?
        if [ "$rc" -eq 0 ]; then
            info=$(security show-keychain-info "$K" 2>&1)
            echo "$(date '+%Y-%m-%d %H:%M:%S') macws-keychain-unlock ready attempt=$attempt info=$info"
            ok=1
            break
        fi
        echo "$(date '+%Y-%m-%d %H:%M:%S') macws-keychain-unlock attempt=$attempt rc=$rc $(cat /private/tmp/macws-keychain-unlock.try 2>/dev/null)"
        sleep 2
    done
    rm -f /private/tmp/macws-keychain-unlock.try
    [ "$ok" -eq 1 ] || echo "$(date '+%Y-%m-%d %H:%M:%S') macws-keychain-unlock failed after retries"
    sleep 30
done
