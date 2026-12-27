// Loaded by Steam's client page. When the theme changes, steam-theme
// rewrites omarchy.css and opens steam://omarchy/retint, which swaps the
// stylesheet in every open window. Steam copies stylesheets added to this page
// into most of its windows by itself, and leaves removing the old one to us.
// Big Picture's menus only get theirs when they open, and Steam keeps no list of
// them, so every window this page opens is remembered here. The store and
// community pages are told, and load the new palette themselves.
(() => {
  const PALETTE = "/css/omarchy.css"

  const opened = new Set()
  const open = window.open
  window.open = function (...args) {
    const popup = open.apply(this, args)
    if (popup) opened.add(popup)
    return popup
  }

  const views = new Set()
  const { Create, Destroy } = SteamClient.BrowserView
  SteamClient.BrowserView.Create = function (...args) {
    const view = Create.apply(this, args)
    views.add(view)
    return view
  }
  SteamClient.BrowserView.Destroy = function (view) {
    views.delete(view)
    return Destroy.call(this, view)
  }

  const documents = () => {
    for (const popup of opened) if (popup.closed) opened.delete(popup)
    return [document, ...Array.from(opened, popup => popup.document)].filter(page => page && palettes(page).length)
  }
  const palettes = page => Array.from(page.querySelectorAll('link[rel="stylesheet"]')).filter(link => new URL(link.href).pathname === PALETTE)

  const age = link => Number(new URL(link.href).search.slice(1))

  const retint = () => {
    const next = document.createElement("link")
    next.rel = "stylesheet"
    next.href = `${PALETTE}?${Date.now()}`

    next.onload = () => {
      for (const page of documents()) {
        const links = palettes(page)
        let fresh = links.find(link => link.href === next.href)
        const drop = () => links.forEach(link => age(link) < age(next) && link.remove())

        if (!fresh) {
          fresh = page.importNode(next)
          links.at(-1).after(fresh)
        }

        // The old palette stays until the new one is ready, so nothing flashes.
        if (fresh.sheet) drop()
        else fresh.addEventListener("load", drop, { once: true })
      }
    }

    document.head.append(next)
    for (const view of views) view.PostMessage("omarchy")
  }

  SteamClient.URL.RegisterForRunSteamURL("omarchy", retint)
})()
