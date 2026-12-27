// Fetches and rewrites the stylesheets the pages ask for, which Steam's servers
// do not let the pages read themselves, and keeps the results: their addresses
// change whenever their contents do.
importScripts("rewrite.js")

const KEPT = 400
const store = caches.open(`stylesheets-${chrome.runtime.getManifest().version}`)

const rewritten = async url => {
  const cache = await store
  const known = await cache.match(url)
  if (known) return known.text()
  const answer = await fetch(url, { credentials: "omit" })
  if (!answer.ok) return ""
  const css = rewriteSteamCss(await answer.text())
  await cache.put(url, new Response(css))
  const keys = await cache.keys()
  await Promise.all(keys.slice(0, Math.max(0, keys.length - KEPT)).map(key => cache.delete(key)))
  return css
}

chrome.runtime.onMessage.addListener((url, sender, reply) => {
  rewritten(url).then(reply, () => reply(""))
  return true
})

chrome.runtime.onInstalled.addListener(async () => {
  const current = `stylesheets-${chrome.runtime.getManifest().version}`
  for (const name of await caches.keys()) if (name !== current) caches.delete(name)
})
