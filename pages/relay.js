// Steam's window tells the pages it shows when the theme changes. Only the
// page's own side can hear it, and Steam keeps a single listener per page, so
// the page's own is called from this one.
(() => {
  const view = globalThis.SteamClient?.BrowserView
  if (!view?.RegisterForMessageFromParent) return

  let listener
  view.RegisterForMessageFromParent((message, ...args) => {
    if (message === "omarchy") dispatchEvent(new Event("omarchy-retint"))
    else listener?.(message, ...args)
  })
  view.RegisterForMessageFromParent = callback => { listener = callback }
})()
