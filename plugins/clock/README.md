# clock.barman

A clock plugin for [Barman](https://github.com/olisikh/barman). It displays the current local time and updates once per tick.

```sh
barman plugin install github:olisikh/barman-plugins/plugins/clock
```

Set `format` in the Barman configuration to a Lua `os.date` format string:

```toml
[plugins.clock]
format = "%H:%M"
```

Pinned checkouts can be reused offline.

## Updating

Run `barman plugin update clock` to fetch the latest revision, or `barman plugin update` to update every Git plugin.

Move the widget within the bar with `barman config layout select clock --widget time=center` (or `left`/`right`) and reorder it with `barman config layout move clock.time --before <item>`.
