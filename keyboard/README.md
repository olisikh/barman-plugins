# keyboard.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows a short label for the current macOS keyboard input layout.

```sh
barman plugin install github:olisikh/barman-plugins/keyboard
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `2` | Seconds between layout checks |
| `icon` | `⌨` | Icon text |

The item defaults to the `#a9b1d6` foreground and 6px padding. Override its appearance with Barman item styles.

The plugin reads the selected keyboard layout from `com.apple.HIToolbox.AppleSelectedInputSources`, falling back to System Events when needed. Layout names are abbreviated using common mappings (`Polish` to `PL`, `U.S.` to `US`, and so on).

Pinned checkouts can be reused offline.
