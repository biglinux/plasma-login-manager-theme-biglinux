# BigLinux theme for Plasma Login

The BigLinux look for KDE's Plasma Login Manager: a translucent card that
blurs the wallpaper behind it, with the clock, the users, the password field,
the desktop choice and a footer with the keyboard, repair and power actions.

Plasma Login is not rebuilt. The package puts a QML module named
`org.kde.breeze.components` first on the greeter's `QML_IMPORT_PATH`; its types
derive from Plasma's own, so everything the login screen sets on them still
reaches the originals.

- `usr/share/biglinux/plasma-login/qml`: the module.
- `usr/lib/biglinux/plasma-login-greeter`: starts the greeter with the module,
  only on package versions where `--check` loaded it without a QML error and
  kept running; otherwise, after a crash, or when the form has not loaded in
  30 s, Plasma's own look starts instead.
- `usr/share/libalpm`: after an update of Plasma Login or the Qt and KDE
  packages the module builds on, copies the BigLinux colors to the greeter's
  account and runs that check.
- `usr/lib/biglinux/plasma-login-wallpaper` with its user units: in each desktop
  user's session, converts the user's wallpaper (JPEG, PNG, WebP, AVIF, HEIC or
  JPEG XL, decoder chosen from the file's first bytes) into a PPM of at most
  3840x2160 in `~/.local/state/biglinux/login-wallpaper.ppm`; when it or the
  NumLock choice changed, sends both over `/run/biglinux-plasma-login-wallpaper.socket`.
- `biglinux-plasma-login-wallpaper.socket` (`Accept=yes`) starts one
  `biglinux-plasma-login-wallpaper@.service` per connection, its instance named
  with the caller's UID from the connection's peer credentials, at most one per
  account at a time. It runs `usr/lib/biglinux/plasma-login-publish` as root:
  reads the message from the connection, capped, and stores the NumLock choice
  and, once its header and exact size check out, the PPM in that UID's slot in
  the greeter's home; then answers. Root opens none of the account's files, and
  nothing waits for the service, so a client that stalls cannot hold the login
  screen.
- `usr/lib/biglinux/plasma-login-wallpaper-pick`: as the greeter's account,
  each time the login screen appears, points it at the last user's published
  wallpaper, or the package's own, and sets NumLock; it reads only the greeter's
  own files.
- `plymouth-quit.service.d` with `usr/lib/biglinux/plasma-login-splash-quit`:
  when Plasma Login is about to start, deactivates the boot splash instead of
  quitting it, so its picture stays on screen instead of the console;
  `biglinux-plasma-login-splash.service` ends Plymouth once the greeter runs.
  With another login screen, or none, Plymouth quits as before.

Checks: `bash tests/publish.test.sh` (the publisher against hostile files and
instance names) and `bash tests/splash.test.sh` (what the boot splash does with
each login screen). `systemd-exposure.json` pins the publisher's and the splash unit's
`systemd-analyze security` score; a change that raises it needs a new review.

Repair opens System Recovery (`big-recovery`), to fix a system
whose desktop no longer starts; it is never kept as the next login's session.
Without `big-recovery` installed, the button is not shown.

The strings use the `plasma-login-manager-theme-biglinux` gettext domain; the
two in the `plasma_login` domain belong to Plasma Login and stay out of the
template:

```bash
cd plasma-login-manager-theme-biglinux
xgettext -L JavaScript --from-code=UTF-8 --keyword=i18nd:2 --add-location=file \
    --package-name=plasma-login-manager-theme-biglinux -o locale/plasma-login-manager-theme-biglinux.pot \
    usr/share/biglinux/plasma-login/qml/org/kde/breeze/components/SessionManagementScreen.qml
sed -i 's/charset=CHARSET/charset=UTF-8/' locale/plasma-login-manager-theme-biglinux.pot
msggrep -v --msgid -F -e 'Login Failed' -e 'Caps Lock is on' \
    -o locale/plasma-login-manager-theme-biglinux.pot locale/plasma-login-manager-theme-biglinux.pot
```

## License

GPL-2.0-or-later, the license of Plasma Login (see `LICENSE`). The QML files
adapted from Breeze keep their LGPL-2.0-or-later headers.
