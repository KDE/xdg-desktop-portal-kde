# xdg-desktop-portal-kde

A backend implementation for [xdg-desktop-portal](http://github.com/flatpak/xdg-desktop-portal)
that is using Qt/KF6.

## Building xdg-desktop-portal-kde

### Dependencies:
 - xdg-desktop-portal (runtime dependency)
 - Qt 6 (build dependency)
 - KDE Frameworks - KCoreAddons, KI18n, KNotifications(build dependency)

### Build instructions:
```
$ mkdir build && cd build
$ cmake .. [your_options]
$ make -j5
$ make install
```

## Testing xdg-desktop-portal-kde

If using systemd, replace an existing running instance by running `systemctl restart --user plasma-xdg-desktop-portal-kde`. You can also `systemctl restart --user xdg-desktop-portal` to make sure the upstream service retains no session state.

Without systemd, you can use `$PREFIX/lib/libexec/xdg-desktop-portal-kde --replace` instead.

The repository [xdg-portal-test-kde](https://invent.kde.org/libraries/xdg-portal-test-kde) contains a simple test application.
