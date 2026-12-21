<p align="center"><img src="assets/icon.png" width="112" height="112" alt="Pause Anything icon"></p>
<h1 align="center">Pause Anything</h1>
<p align="center"><b>Pause any game on your Mac, even the ones you can't pause. Free.</b></p>
<p align="center"><img src="assets/hero.png" width="880" alt="A game, half running and half frozen under ice, with the right Option key"></p>

Pause Anything is a free, open-source menu bar app that pauses any offline Mac or Windows game with one key, even in cutscenes and games with no pause button.

Tap **right Option** and the game in front freezes over. Tap again, the ice shatters and you're back where you were.

<p align="center"><img src="assets/demo.gif" width="800" alt="A game freezing over, then the ice shattering as it resumes"></p>

- **Works on apps too**, if one is eating your battery.
- **0% CPU while frozen**, in our tests.
- **No permissions needed.** It doesn't read your typing or record your screen.
- **Safe by design.** If Pause Anything crashes, a small helper wakes your game up. Keys like ⌘Q are blocked while a frozen game is in front, so they can't land when it wakes.
- No account, no tracking, no network connection at all.

## Install

Download the .dmg (arm64 for Apple Silicon, x64 for Intel) from the [latest release](https://github.com/hollowbit-dev/pause-anything/releases/latest) and drag it to Applications. It isn't signed with Apple yet, so macOS blocks the first open: go to **System Settings → Privacy & Security** and click **Open Anyway**. Needs macOS 14 or later.

## Tested games

| Game | How it runs | Result |
|---|---|---|
| Five Nights at Freddy's | Windows, fullscreen, through Wine | Works |
| Doki Doki Literature Club | Mac | Works |

Tried another? [Tell us](https://github.com/hollowbit-dev/pause-anything/issues) and it goes on the list.

## Good to know

- **Online games disconnect** if you pause them. Roblox is blocked for that reason.
- macOS apps, terminals and Steam itself are blocked for safety.
- A frozen game keeps its memory. Resume it before you shut down, or unsaved progress is lost.
- Switching away from a fullscreen Windows game with ⌘Tab may minimise it when it wakes, as it normally does.
- Not tested yet: Intel Macs, controllers, two monitors and sleep.

## How it works

macOS can stop and continue a program (`SIGSTOP` and `SIGCONT`). Pause Anything does that to the game and everything it started, and draws the ice on top. If you like the Terminal, `kill -STOP <pid>` is the same trick.

## Support Hollowbit

Pause Anything is free and always will be. If it saved you some time, you can leave a tip on [Ko-fi](https://ko-fi.com/hollowbit). It helps me keep making free apps.

## Thanks

- [Universal Pause Button](https://github.com/ryanries/UniversalPauseButton) by Ryan Ries, which did this first on Windows. No code is shared, but the idea deserves the credit. On Windows? Use theirs.
- [HotKey](https://github.com/soffes/HotKey) by Sam Soffes (MIT), used for blocking keys while a game is frozen.

## Build

```sh
./build.sh        # needs the Xcode command line tools
```

MIT licence. Made by [Hollowbit Studio](https://hollowbit.dev).

Also from the maker: [Mendrail](https://mendrail.com/check), a free break test for apps built with AI tools.
