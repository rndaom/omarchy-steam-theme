// Runs in the store, community and support pages Steam shows. Every stylesheet
// of the page gets a rewritten copy, adopted in the same order after them, so
// the page itself is never changed. The palette they read is omarchy.css, which
// steam-theme writes next to this file.
(() => {
  const copies = new Map()
  const palette = new CSSStyleSheet()
  const extras = new CSSStyleSheet()
  const hold = new CSSStyleSheet()
  hold.replaceSync("html{visibility:hidden!important}")

  const ours = new Set([palette, extras, hold])
  const own = name => fetch(chrome.runtime.getURL(name), { cache: "no-store" }).then(answer => answer.text())

  const adopt = (...first) => {
    const theirs = Array.from(document.adoptedStyleSheets).filter(sheet => !ours.has(sheet))
    const copied = Array.from(document.styleSheets, sheet => copies.get(sheet.ownerNode)?.sheet).filter(Boolean)
    const next = [...theirs, palette, ...copied, extras, ...first]
    if (next.length !== document.adoptedStyleSheets.length || next.some((sheet, i) => sheet !== document.adoptedStyleSheets[i])) document.adoptedStyleSheets = next
  }

  const copy = async node => {
    const source = node.localName === "style" ? node.textContent : node.href
    if (copies.get(node)?.source === source) return copies.get(node).done
    const entry = { source }
    copies.set(node, entry)
    entry.done = (async () => {
      const inline = node.localName === "style"
      const css = inline ? rewriteSteamCss(source) : await chrome.runtime.sendMessage(source).catch(() => "")
      if (!css || copies.get(node) !== entry) return
      entry.sheet = new CSSStyleSheet({ baseURL: inline ? document.baseURI : source, media: node.media })
      entry.sheet.replaceSync(css)
      ours.add(entry.sheet)
    })()
    return entry.done
  }

  let queued
  const refresh = () => queued ??= Promise.resolve().then(async () => {
    queued = undefined
    const nodes = document.querySelectorAll('link[rel="stylesheet"][href], style')
    await Promise.all(Array.from(nodes, copy))
    adopt(...(held ? [hold] : []))
  })

  // Nothing shows until the first copies are in place, so the page does not
  // flash Steam's blue, but never for long.
  let held = window === top
  const release = () => {
    held = false
    adopt()
  }
  adopt(...(held ? [hold] : []))
  setTimeout(release, 1000)

  const recolor = () => own("omarchy.css").then(css => css && palette.replaceSync(css))
  const ready = Promise.all([recolor(), own("pages.css").then(css => extras.replaceSync(css))])

  new MutationObserver(changes => {
    if (changes.some(({ target, addedNodes }) => target.localName === "style" || Array.from(addedNodes).some(node => node.localName === "link" || node.localName === "style" || node.firstElementChild))) refresh()
  }).observe(document, { childList: true, subtree: true })
  document.addEventListener("load", event => event.target.localName === "link" && refresh(), true)
  document.addEventListener("DOMContentLoaded", () => ready.then(refresh).then(release), { once: true })
  addEventListener("omarchy-retint", recolor)
})()
