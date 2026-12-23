const pkgs = process.argv.slice(2)
for (const pkg of pkgs) {
  try {
    const res = await fetch(`https://packages.macports.org/${pkg}/`)
    const html = await res.text()
    const links = [...html.matchAll(/href="([^"]*darwin_22\.arm64[^"]*\.tbz2)"/g)].map(m => m[1])
    const uniq = [...new Set(links)]
    console.log(`--- ${pkg} status=${res.status} bytes=${html.length} found=${uniq.length}`)
    for (const l of uniq.slice(0, 12)) console.log(l)
  } catch (e) {
    console.log(`--- ${pkg} ERROR ${e.message}`)
  }
}
