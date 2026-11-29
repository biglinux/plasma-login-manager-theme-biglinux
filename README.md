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
  only on package versions where `--check` loaded it without a QML error;
  otherwise, and after a crash, Plasma's own look starts instead.
- `usr/share/libalpm`: after an update of Plasma Login or the Qt and KDE
  packages the module builds on, copies the BigLinux colors to the greeter's
  account and runs that check.
- `usr/lib/biglinux/plasma-login-wallpaper` with its user units: in each desktop
  user's session, leaves the user's wallpaper in
  `/var/lib/biglinux/plasma-login-wallpapers`, named by UID.
- `usr/lib/biglinux/plasma-login-wallpaper-pick`: as the greeter's account,
  each time the login screen appears, takes the last user's wallpaper from
  there (a regular file that user owns, under 64 MiB) or the package's own. No
  step runs as root and no file is writable by every account.
- `usr/lib/biglinux/plasma-login-prepare`: turns NumLock on in the greeter when
  the last user to log in has Plasma turn it on.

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
