# Pomodoro

A small focus timer for Barman. The filled indicator is red during focus and green during the break; it uses a native SF Symbol rather than emoji. Hover for a compact duration picker, left-click the bar item to start 25 minutes, or right-click for the timer menu. Starting another duration replaces the current timer; choose **Cancel timer** to stop it.

The 5, 15, and 25-minute sessions have a 5-minute break; the 50-minute session has a 10-minute break. The timer plays the original macOS ScreenReader `TrackingOn.aiff` at start and `GuideSuccess.aiff` three times at each transition. Sounds run asynchronously and silently fail if macOS no longer provides those files.

```sh
barman plugin install github:olisikh/barman-plugins/pomodoro
```

The current deadline is stored in the plugin's private Barman cache so that a reload can restore it. While Barman is stopped the countdown continues according to the wall clock, but sounds play only when the plugin is running again. If both phases have elapsed, both transition sounds are scheduled at the next tick. Clock changes during a restart can affect the recovered deadline.

The item is `pomodoro.status`; its stable content nodes are `timer`, `indicator`, and `time`. Popup nodes include `popup-root`, `heading`, `title`, `subtitle`, `durations`, `start-5`, `start-15`, `start-25`, `start-50`, and `cancel`. They can be styled using Barman selectors.
