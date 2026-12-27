<p align="center">
  <img src="assets/header.webp" width="100%" alt="Steam theme for Omarchy">
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#before-you-install">Before you install</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="https://github.com/rndaom/omarchy-steam-theme/releases/latest">Video with sound</a>
</p>

Steam in the colors, corners and font of your Omarchy theme. Switch themes while Steam is open and it changes with the rest of the desktop, in light and dark themes alike.

<p align="center">
  <img src="assets/promo.webp" width="960" alt="Steam changing color as the Omarchy theme changes">
</p>

## What it covers

- **The client:** library, downloads, friends, settings, dialogs, menus, Big Picture, the sign-in window, the startup splash and the updater.
- **Valve's pages:** the store, community, Workshop, support, sign-in and checkout.
- **Left alone:** game artwork and the in-game performance overlay.

<table>
  <tr>
    <td width="50%"><img src="assets/library.webp" alt="Steam library in Tokyo Night"><br><b>Library</b> · Tokyo Night</td>
    <td width="50%"><img src="assets/store.webp" alt="Steam store page in Afterglow"><br><b>Store</b> · Afterglow</td>
  </tr>
  <tr>
    <td width="50%"><img src="assets/workshop.webp" alt="Steam Workshop in Nord"><br><b>Workshop</b> · Nord</td>
    <td width="50%"><img src="assets/settings.webp" alt="Steam settings in Gruvbox"><br><b>Settings</b> · Gruvbox</td>
  </tr>
  <tr>
    <td width="50%"><img src="assets/library-light.webp" alt="Steam library in Catppuccin Latte"><br><b>Library</b> · Catppuccin Latte</td>
    <td width="50%"><img src="assets/store-dark.webp" alt="Steam store page in Matte Black"><br><b>Store</b> · Matte Black</td>
  </tr>
</table>

## Before you install

- Valve's [Steam Subscriber Agreement](https://store.steampowered.com/subscriber_agreement/) does not allow modifying Steam's software, and this changes files in Steam's folder. Whether to use it is your call.
- A Steam update can break the theme until the plugin is updated. Turning the plugin off puts Steam's own files back.
- It doesn't work together with another Steam theme. If one is installed, the client is left as it is.

## Install

```bash
omarchy plugin add https://github.com/rndaom/omarchy-steam-theme.git --enable
```

Restart Steam once afterwards.

To turn it off, run this and restart Steam again. Steam's own files are put back.

```bash
omarchy plugin disable rndaom.steam-theme
```

`omarchy plugin remove rndaom.steam-theme` puts them back too.

## How it works

- `Service.qml` runs `steam-theme start` when the shell starts, and when the corners or the font change.
- `steam-theme` replaces the stylesheets in `~/.local/share/Steam/steamui/css`. Every color, corner radius and typeface becomes a variable with Steam's own value as the fallback, so nothing depends on Steam's class names. Steam checks the size of its files at startup, so each replaced file keeps its size. A file is only replaced while it matches Steam's install manifest, and the original is kept in `steamui/omarchy/`.
- `steam.css.tpl` holds the variables, filled in from the current theme. A theme switch rewrites only that file.
- `client.js` runs in Steam's client and loads the new colors into the open windows.
- `pages/` is an extension for Steam's built-in browser, which restyles Valve's pages as they load. It can only reach Valve's sites, it changes only how they look, and it opens no debugging port.
- `Updater.qml` covers the two windows Steam draws without a stylesheet, the updater and the startup splash, with a live picture of them in the theme's colors, made by `updater.frag`. Clicks go through to Steam's window.
- `omarchy-steam-theme.path`, a systemd user unit that lasts until you log out, watches for theme switches, Steam updates and the plugin being turned off. It runs a copy of the plugin kept in `~/.local/state/omarchy/steam-theme`, so Steam's files can still be put back after the plugin's folder is deleted.

After changing the rewriting, raise `FORMAT` in `steam-theme` and the version in `pages/manifest.json`, so existing copies are made again. After changing `updater.frag`, compile it:

```bash
/usr/lib/qt6/bin/qsb --glsl "300 es,120,150" -o updater.frag.qsb updater.frag
```

## Tests

```bash
test/run.sh
```

## License

[MIT](LICENSE). Game artwork and wallpapers in the screenshots belong to their owners.
