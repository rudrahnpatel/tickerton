# Tickerton

A game for learning to invest. Every building on the street is a listed company, and
you can own a piece of any of them. Practise in an invented town, then trade real companies
on the NSE, the BSE or in the US at current prices, with pretend money. Read their accounts, decide what they are worth,
buy, and find out at the end of the season whether you were right or only lucky.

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
The practice town works offline.

## Live markets

![The NSE street with real companies, their published accounts and prices](docs/live.png)

| Market | Companies | Starting money |
|---|---|---|
| NSE | 12, such as Reliance, TCS and Titan | ₹1,00,000 |
| BSE | the same 12, at BSE prices | ₹1,00,000 |
| US | 13, such as Apple, Costco and Ford | $10,000 |

- **Real time, real numbers.** Current prices, two years of daily prices, and the yearly
  accounts each company published. A live market runs on its exchange's own clock and cannot
  be sped up. An order placed while it is shut waits and fills at the next opening price.
- **Real rules.** Each market's charges and taxes on a sale, price limits and trading halts.
- **Prices can be late.** They come from Yahoo Finance, and the game shows how old each one is.
  For the BSE, where Yahoo keeps little history for some companies, older days on the chart come
  from the NSE.
- Opening a market for the first time takes a minute or two, because the game asks slowly. It goes on in the
  background while you play, and nothing is lost if you close the game halfway.
- **Not in the browser.** Web pages are not allowed to read these prices, so the web version has
  the practice town only.

The prices come from the public addresses behind Yahoo Finance's website. That is not an official
service: it can change or stop, and Yahoo's terms decide what it may be used for. Read them, or
switch `scripts/live/feed.gd` to a paid data provider, before offering the game to the public.

## Your progress on every device

Progress saves by itself on your device. Sign in with Google in Settings and it follows you between
phone, computer and browser, through a private folder in your own Google Drive. There is no server.

Google sign-in has to be switched on once by whoever builds the game:
[docs/google-sign-in.md](docs/google-sign-in.md).

## Install

**[Download the latest version](https://github.com/rudrahnpatel/tickerton/releases/latest)**

| Platform | File | Notes |
|---|---|---|
| Android 7+ (64-bit) | `.apk` | Allow installs from your browser or file manager when asked. |
| Windows 10+ | `-windows.zip` | Not code-signed, so SmartScreen may warn. Choose *More info*, then *Run anyway*. |
| Linux x86-64 | `-linux.zip` | Unpack it and open `Tickerton.x86_64`. |
| Web | `-web.zip` | Put it on any static host. To try it locally: `python3 -m http.server` in that folder. |

The Android, Windows and Linux versions update themselves from this repository's releases.

## Work on it

Open the folder in [Godot 4.7.2](https://godotengine.org) and press play.

```
tools/test.sh                  # every check: rules, lessons, games, whole seasons, a finger on every button, nothing past the edge
tools/build.sh                 # release builds of all four into build/
tools/build.sh Linux Web       # or only some
tools/mc.py 200                # is the market still fair? plays 200 seasons with simple robots
tools/shots.sh 540x1170 out a b c d e l g u   # pictures of every screen
tools/release.sh 1.2.0 notes.md   # build, check and publish a version (docs/releasing.md)
```

Android builds need the Android SDK and Java set in Godot's editor settings, and a
signing key in `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD`. Android
only updates an app signed with the same key: see [docs/releasing.md](docs/releasing.md). The Google sign-in library in
`addons/tickerton_google` is ready built; `tools/build_android_plugin.sh` rebuilds it from source.

| Folder | What is in it |
|---|---|
| `scripts/sim` | The market: companies with linked statements, prices, portfolio, grading |
| `scripts/live` | Live markets: fetching prices and accounts, the exchange's clock, orders |
| `scripts/cloud` | Google sign-in, the save in Drive, and joining two devices' progress |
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

Made with [Godot](https://godotengine.org) (MIT). Fonts: Bungee, Barlow, Hind and Noto (SIL OFL).
Icons: Phosphor (MIT). Licence texts sit beside the files in `assets`.

The town's companies, prices and news are invented. Live markets show real companies, and the game is
not connected with them, with Yahoo or with any exchange. It never places a real order. This is a game,
not financial advice.
