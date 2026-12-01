# Azen Panel Widgets

Two small, self-contained KDE Plasma 6 panel widgets that make the desktop feel a
bit more like Windows 10/11.

| Widget | What it does |
| --- | --- |
| **Azen Clock** (`com.azen.clock`) | Digital clock whose time/date lines can hug the left, center or **right** edge of the widget (right = Windows 10 style). Clicking it opens a month calendar. |
| **Azen Notification Center** (`com.azen.notifycenter`) | Windows 11 style notification popup: notification history, plus quick cards for a one-click NVazen update check and KDE news. |

![Panel](docs/panel.png)

## Requirements

- KDE Plasma 6.x (developed and tested on 6.8.3) with Qt 6
- `kpackagetool6` (part of KF6)
- `python3` and network access — only for the KDE News card

## Install

```sh
git clone https://github.com/AzenDev2026/azen-panel-widgets.git
cd azen-panel-widgets
./install.sh
```

Or install each package by hand:

```sh
kpackagetool6 -t Plasma/Applet -i clock
kpackagetool6 -t Plasma/Applet -i notifycenter
```

Then right-click the panel → **Enter Edit Mode** → **Add or Manage Widgets…** and
search for "Azen".

Everything is installed as a normal user package under
`~/.local/share/plasma/plasmoids/`; nothing in `/usr` is patched.

## Azen Clock

![Clock settings](docs/clock-settings.png)

Right-click the widget → **Configure Azen Clock…**:

- **Text alignment** — left / center / right. `Right` reproduces the Windows 10
  corner clock: time on top, date below, both flush with the right edge.
- **Date format** / **Time format** — any Qt format string, e.g. `ddd d MMM` and
  `HH:mm`.
- **Font size**, **Weight**, **Font** — defaults to `Noto Sans CJK SC` at Bold
  with tight line spacing; set the weight to Medium/Regular for a lighter look.

Clicking the clock opens a Monday-first month calendar with today highlighted;
the arrows change the month and **Today** jumps back.

### Why not just style the stock clock?

In Plasma 6.8 the stock `digitalclock` applet is a C++ plugin with its QML
compiled into the `.so`, so there is no QML source to tweak. This package is a
small reimplementation that keeps the useful bits (time, date, calendar) and adds
the alignment option.

## Azen Notification Center

![Notification center](docs/notification-center.png)

- A bell in the panel with an unread badge; left-click opens the popup.
- **History** — app icon, app name, time, title and body for every recent
  notification. Click a card to run its default action, `×` to dismiss it, and
  **Clear all** to wipe the history.
- **NVazen Update** — *Check* runs `nvazen_update --check` and shows the result
  (`Up to date` / `Update available: v0.2.0` / errors); the arrow opens the
  updater GUI.
- **KDE News** — pulls the latest posts from
  [Planet KDE](https://planet.kde.org/index.xml), Plasma-related items first.
  Click a headline to open it in the browser; the refresh button reloads.

System notification popups are **not** replaced: the notification server hosted
by the system tray still shows them, this widget only adds a Windows 11 style
place to read them again.

### Helper scripts

`notifycenter/contents/scripts/` contains the small helpers the QML calls:

| Script | Purpose |
| --- | --- |
| `azen-update-check` | Runs `nvazen_update --check` (exit 0 = up to date, 100 = update available) and prints `STATUS=…` plus `LOG: …` lines for the widget. |
| `azen-kde-news` | Fetches and parses the Planet KDE RSS feed, prints `title<TAB>url<TAB>date`. |
| `azen-open-updater` | Launches the NVazen updater in the background. |

## Notes / troubleshooting

- Plasma caches QML components inside the running `plasmashell` process. After
  editing a widget you need to reinstall it, clear the cache and restart the
  shell:

  ```sh
  kpackagetool6 -t Plasma/Applet -u clock
  rm -rf ~/.cache/plasmashell/qmlcache
  busctl --user call org.freedesktop.systemd1 /org/freedesktop/systemd1 \
      org.freedesktop.systemd1.Manager KillUnit \
      ssi plasma-plasmashell.service main 9
  ```

  (The service restarts automatically.)
- KConfig caches settings per applet id: if you change the defaults in
  `contents/config/main.xml` for an applet that already exists, update its saved
  values too (or remove and re-add the widget).

## License

MIT — see [LICENSE](LICENSE).
