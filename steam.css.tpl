/* The theme colors steam-theme builds the Steam client's palette
   from, and the chrome it adds on top. The --om-* variables come from there:
   n0 to n100 run from the background to the foreground in steps of 2, each
   color has a -text that reads on the background, an -on that reads on it, a
   -fill the foreground reads on, a -low and a -dim, --om-light is 1 in a light
   theme, and --om-radius is Hyprland's rounding. Only class names Steam keeps
   between updates are used here; the generated ones change. The Friends and
   chat windows are .friendsui-container, every other window is .DesktopUI. */
:root {
  --omarchy-background: {{ background }};
  --omarchy-foreground: {{ foreground }};
  --omarchy-accent: {{ accent }};
  --omarchy-red: {{ red }};
  --omarchy-orange: {{ orange }};
  --omarchy-yellow: {{ yellow }};
  --omarchy-green: {{ green }};
  --omarchy-cyan: {{ cyan }};
  --omarchy-magenta: {{ magenta }};
}

::selection { background: {{ selection }}; color: {{ bright_foreground }}; }

::-webkit-scrollbar { width: 8px !important; height: 8px !important; background: transparent !important; }
::-webkit-scrollbar-track, ::-webkit-scrollbar-corner { background: transparent !important; }
::-webkit-scrollbar-thumb { background: {{ mix background foreground 25% }} !important; border: 0 !important; border-radius: var(--om-radius) !important; }
::-webkit-scrollbar-thumb:hover { background: {{ mix background foreground 40% }} !important; }

/* Buttons: the shell's control frame, drawn inside so nothing moves. */
:is(.DesktopUI, .friendsui-container) .DialogButton,
.DesktopUI button[type="submit"] {
  background: {{ mix background foreground 4% }} !important;
  color: {{ foreground }} !important;
  border-radius: var(--om-radius) !important;
  box-shadow: inset 0 0 0 1px {{ mix background foreground 40% }} !important;
}
:is(.DesktopUI, .friendsui-container) .DialogButton:not(:disabled, .Disabled):hover,
.DesktopUI button[type="submit"]:not(:disabled):hover {
  background: {{ mix background foreground 8% }} !important;
  box-shadow: inset 0 0 0 1px {{ accent }} !important;
}
:is(.DesktopUI, .friendsui-container) .DialogButton.Primary,
.DesktopUI button[type="submit"] {
  background: {{ mix background foreground 18% }} !important;
  box-shadow: none !important;
  font-weight: 700;
}
:is(.DesktopUI, .friendsui-container) .DialogButton.Primary:not(:disabled, .Disabled):hover,
.DesktopUI button[type="submit"]:not(:disabled):hover {
  background: var(--om-accent-fill) !important;
  box-shadow: none !important;
}
:is(.DesktopUI, .friendsui-container) .DialogButton.Destructive { color: var(--om-red-text) !important; }
:is(.DesktopUI, .friendsui-container) .DialogButton:is(:disabled, .Disabled) { opacity: 0.4 !important; }
:is(.DesktopUI, .friendsui-container) .DialogButton:before { display: none !important; }

/* Fields. Kept weak, so the places Steam draws one without a box still win. */
:where(.DesktopUI, .friendsui-container) .DialogInput,
:where(.DesktopUI, .friendsui-container) .DialogTextInputBase,
:where(.DesktopUI, .friendsui-container) .DialogDropDown,
:where(:is(.DesktopUI, .friendsui-container) input:is([type="text"], [type="password"]):not([class*="earch" i])) {
  background-color: {{ mix background foreground 4% }} !important;
  border-radius: var(--om-radius) !important;
  box-shadow: inset 0 0 0 1px {{ mix background foreground 40% }} !important;
}
:where(.DesktopUI, .friendsui-container) .DialogInput:where(:focus),
:where(.DesktopUI, .friendsui-container) .DialogTextInputBase:where(:focus),
:where(.DesktopUI, .friendsui-container) .DialogDropDown:where(:hover, :focus, .Active),
:where(:is(.DesktopUI, .friendsui-container) input:is([type="text"], [type="password"]):not([class*="earch" i]):focus) {
  box-shadow: inset 0 0 0 1px {{ accent }} !important;
}
:is(.DesktopUI, .friendsui-container) [role="checkbox"]:has(> div > .SVGIcon_Check) { background: transparent !important; }
:is(.DesktopUI, .friendsui-container) [role="checkbox"] > div:has(> .SVGIcon_Check) {
  background: {{ mix background foreground 4% }} !important;
  box-shadow: inset 0 0 0 1px {{ mix background foreground 40% }} !important;
}

/* Steam halves away friends, which is too faint in a theme's own colors. */
:is(.DesktopUI, .friendsui-container) .friend.awayOrSnooze .labelHolder { opacity: 0.75 !important; }

/* The tick is drawn as a blue gradient, and a full rounding makes the box a
   radio button. */
.DialogCheckbox {
  border-radius: min(var(--om-radius), 4px) !important;
  box-shadow: inset 0 0 0 1px {{ mix background foreground 40% }} !important;
}
.SVGIcon_DialogCheck stop { stop-color: {{ accent }} !important; }

/* A switch that is on, in the accent itself: a tint is too close to off. */
[role="checkbox"][aria-checked="true"]:not(.DialogCheckbox, .DialogCheckbox_Container) > div:first-child:before { background: {{ accent }} !important; }

/* Steam removes the keyboard's focus outline. */
:is(.DesktopUI, .friendsui-container) :is(.DialogButton, [role="checkbox"], [role="radio"], [role="slider"]):focus-visible {
  outline: 1px solid {{ accent }} !important;
  outline-offset: 1px;
}

/* Dialogs are flat. One in a window of its own has Hyprland's border; one
   inside another window is framed in the accent as Omarchy's popups are. */
.ModalDialogPopup .DialogContent,
.GenericConfirmDialog {
  background: {{ background }} !important;
  border-radius: 0 !important;
  box-shadow: none !important;
}
.GenericConfirmDialog:not(.ModalDialogPopup *) {
  border: 2px solid {{ accent }} !important;
  border-radius: var(--om-radius) !important;
}
.ModalPosition_TopBar { background: none !important; }

/* Menus. The outline is drawn over the rows, which reach the edge, and some
   menus are a fraction of a pixel wider than the window they are in. */
:is(.DesktopUI, .friendsui-container) :is(.visible.ready:has(.contextMenuItem), .DialogMenuPosition.visible) {
  outline: 1px solid {{ mix background foreground 40% }};
  outline-offset: -1px;
  border-radius: var(--om-radius);
  box-sizing: border-box;
  max-width: 100vw;
  overflow: hidden auto;
}
.SVGIcon_DownArrowContextMenu { fill: currentColor !important; }
:is(.DesktopUI, .friendsui-container) [role="option"]:is(:hover, :focus) { background: var(--om-accent-fill) !important; }
:is(.DesktopUI, .friendsui-container) [role="option"][aria-selected="true"]:not(:hover, :focus) { color: var(--om-accent-text) !important; }

/* Typed text does not inherit the page's font. */
:where(input, textarea, select, button) { font-family: var(--om-font); }
.friendSearchInput { --friend-search-placeholder-color: var(--om-n64) !important; }

/* A blue glow behind your own name in the friends list. */
.statusHeaderGlow { display: none !important; }

/* A QR code only scans on white. */
[style*="--qr-bright-color"]:has(> img), [style*="--qr-bright-color"] > img { background: #fff !important; border-color: #fff !important; }

/* White that Steam writes into its pages, and its white pictures, which a
   light theme has to turn over: the spinner, and the icons in images/ and in a
   game's feature list (52 by 32, built into the page). */
:is([style^="color: white"], [style*="; color: white"], [style^="color: rgb(255, 255, 255)"], [style*="; color: rgb(255, 255, 255)"]) { color: var(--om-n100) !important; }
img[src*="steam_spinner"] { filter: grayscale(1) invert(var(--om-light)); }
img:is([src*="images/ico_"], [src*="images/icon_"], [src^="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAADQAAAAg"]) { filter: invert(var(--om-light)); }

/* Big Picture's button hints keep their colors when they are turned over. */
img[src*="/steaminputglyphs/"] { filter: invert(var(--om-light)) hue-rotate(calc(var(--om-light) * 180deg)); }

/* The blue picture that stands in for missing artwork, under the game's name:
   pushed out of its own box, which is painted instead. */
img[src^="data:image/svg+xml;base64,PHN2ZwogIHdpZHRoPSIxMDAiCiAgaGVpZ2h0PSIxMDAi"] { object-position: -9999px; background: {{ mix background foreground 14% }}; }

/* The sign-in window's dark grid. Hidden, not removed: Steam waits for it. */
img[src*="client_login_bg_grid"] { visibility: hidden; }
