# Steam theme for Omarchy

Steam in the colors, corners and font of your Omarchy theme. It follows every theme switch while Steam is open.

It covers the library, downloads, friends, settings, dialogs, menus and Big Picture, and the store, community and support pages. Sign-in and checkout pages are left alone, and so are game artwork, the updater and the in-game performance overlay.

## Before you install

- Valve's [Steam Subscriber Agreement](https://store.steampowered.com/subscriber_agreement/) does not allow modifying Steam's software, and this changes files in Steam's folder. Whether to use it is your call.
- A Steam update can break the theme until the plugin is updated. Turning the plugin off puts Steam's own files back.
- It doesn't work together with another Steam theme. If one is installed, the client is left as it is.

## Setup

```bash
omarchy plugin add https://github.com/rndaom/omarchy-steam-theme.git --enable
```

Restart Steam once afterwards. To turn it off, run this and restart Steam again:

```bash
omarchy plugin disable rndaom.steam-theme
```

`omarchy plugin remove rndaom.steam-theme` puts Steam's files back too.

## How it works

- `Service.qml` runs `steam-theme start` when the shell starts, and when the corners or the font change.
- `steam-theme` replaces the stylesheets in `~/.local/share/Steam/steamui/css`. Every color, corner radius and typeface becomes a variable with Steam's own value as the fallback, so nothing depends on Steam's class names. Steam checks the size of its files at startup, so each replaced file keeps its size. A file is only replaced while it matches Steam's install manifest, and the original is kept in `steamui/omarchy/`.
- `steam.css.tpl` holds the variables, filled in from the current theme. A theme switch rewrites only that file.
- `client.js` runs in Steam's client and loads the new colors into the open windows.
- `pages/` is an extension for Steam's built-in browser, which restyles Valve's pages as they load. It can only reach Valve's sites, and it opens no debugging port.
- `omarchy-steam-theme.path`, a systemd user unit that lasts until you log out, watches for theme switches, Steam updates and the plugin being turned off. It runs a copy of the plugin kept in `~/.local/state/omarchy/steam-theme`, so Steam's files can still be put back after the plugin's folder is deleted.

After changing the rewriting, raise `FORMAT` in `steam-theme` and the version in `pages/manifest.json`, so existing copies are made again.

## Tests

```bash
test/run.sh
```
