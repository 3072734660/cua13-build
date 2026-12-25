import sqlite3, os
p='/Users/root/Library/Keychains/login.keychain-db'
print('exists', os.path.exists(p), 'size', os.path.getsize(p) if os.path.exists(p) else None)
try:
    c=sqlite3.connect('file:'+p+'?mode=ro', uri=True)
    names=c.execute("select name, type from sqlite_master").fetchall()
    print('objects', names)
    for n,t in names:
        if t=='table':
            try: print(' ', n, c.execute('select count(*) from "'+n+'"').fetchone()[0])
            except Exception as e: print(' ', n, 'err', e)
    print('integrity', c.execute('pragma integrity_check').fetchall())
    c.close()
except Exception as e:
    print('SQLITE_ERROR', repr(e))
