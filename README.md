# Tickerton

A game for learning to invest. Every building on the street is a listed company, and
you can own a piece of any of them. Read their accounts, decide what they are worth,
buy with pretend money, and find out at the end of the season whether you were right
or only lucky.

Runs natively on Android, Windows and Linux, and in a web browser.

![The town](docs/town.png)

![Reading reports, charts, valuation and the buy ticket on a phone](docs/phone.png)

## How it plays

- **The town shows the businesses.** Growing companies add floors, thin margins mean
  dark windows, heavy debt means scaffolding. The weather is the market's mood. The
  price tag on the pavement is a separate thing, and that gap is the game.
- **Twelve companies, dealt afresh each season.** One may be a quiet bargain, one may
  be cooking its books. The names never help you. The accounts do.
- **Buying asks why.** Pick a reason and the game checks it against the numbers. The
  report card at the end separates good decisions from good luck.
- **An index fund is the score to beat.**
- **17 short lessons** with Bo the bull and Bea the bear: shares, the three financial
  statements, valuation, charts, stop-losses and your own bad habits.
- **Four practice games:** compare two companies, find the red flag in a set of
  accounts, trade an unknown chart, and price a share in your head.

A season is three years and can be paused, sped up or skipped to the next report day.
Progress saves by itself, on your device only. The game never goes online.

## Install

| Platform | File | Notes |
|---|---|---|
| Android 7+ (64-bit) | `Tickerton.apk` | Allow installs from your browser or file manager when asked. |
| Windows 10+ | `Tickerton.exe` | Not code-signed, so SmartScreen may warn. Choose *More info*, then *Run anyway*. |
| Linux x86-64 | `Tickerton.x86_64` | `chmod +x Tickerton.x86_64`, then run it. |
| Web | the `web` folder | Put it on any static host. To try it locally: `python3 -m http.server` in that folder. |

## Work on it

Open the folder in [Godot 4.7.2](https://godotengine.org) and press play. No plugins.

```
tools/test.sh                  # every check: rules, all lessons, all games, whole seasons
tools/build.sh                 # release builds of all four into build/
tools/build.sh Linux Web       # or only some
tools/mc.py 200                # is the market still fair? plays 200 seasons with simple robots
tools/shots.sh 540x1170 out a b c d e   # pictures of every screen
```

Android builds need the Android SDK and Java set in Godot's editor settings, and a
signing key in `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD`. Android
only updates an app signed with the same key, so keep yours safe.

| Folder | What is in it |
|---|---|
| `scripts/sim` | The market: companies with linked statements, prices, portfolio, grading |
| `scripts/data` | Company descriptions, news, lessons, glossary. Start here to change the words |
| `scripts/ui` | Colours, buttons, charts, and all artwork, drawn as SVG from code |
| `scripts/screens` | One file per screen or practice game |

### How prices work

Each company has a true value: the cash it will earn, discounted at 9% a year. Its price
wanders around that value. About half of any slow mispricing fades each year, news noise fades
in weeks, and the market's mood pushes everyone the same way. So patience and evidence tend
to win, but not every time.

`tools/mc.py` keeps that honest. In 200 simulated seasons, picking companies on evidence
beat the fund in 90% of them. Buying only on a low P/E did so in 38%, and chasing what
had risen most in 26%. Real markets are far less generous.

## Credits

Made with [Godot](https://godotengine.org) (MIT). Fonts: Bungee, Barlow and Noto (SIL OFL).
Icons: Phosphor (MIT). Licence texts sit beside the files in `assets`.

The companies, prices and news are invented. This is a game, not financial advice.
