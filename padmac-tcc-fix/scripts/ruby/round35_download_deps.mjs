import fs from 'node:fs'
import path from 'node:path'

const outDir = 'ipadpro\\compatfix_20261220'
const files = [
  ['zlib', 'zlib-1.4_0.darwin_22.arm64.tbz2'],
  ['libyaml', 'libyaml-0.2.5_0.darwin_22.arm64.tbz2'],
  ['libffi', 'libffi-3.6.0_0.darwin_22.arm64.tbz2'],
  ['openssl3', 'openssl3-3.6.5_1.darwin_22.64-tmp'],
]
// Fix filename (avoid typo in literal above)
files[3][1] = 'openssl3-3.6.5_1.darwin_22.arm64.tbz2'

for (const [pkg, name] of files) {
  const dest = path.join(outDir, name)
  if (fs.existsSync(dest) && fs.statSync(dest).size > 0) {
    console.log('exists', name, fs.statSync(dest).size)
    continue
  }
  const url = `https://packages.macports.org/${pkg}/${name}`
  console.log('fetch', url)
  const t0 = Date.now()
  try {
    const res = await fetch(url)
    console.log('status', res.status, res.headers.get('content-length'))
    if (!res.ok) throw new Error(`HTTP ${res.status}`)
    const buf = Buffer.from(await res.arrayBuffer())
    fs.writeFileSync(dest, buf)
    console.log('wrote', dest, buf.length, 'ms', Date.now() - t0)
  } catch (e) {
    console.log('ERROR', e.message)
  }
}
