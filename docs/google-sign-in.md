# Turning on Google sign-in

Sign-in lets a player carry their XP, lessons and market accounts between devices. The game keeps one
file in a hidden folder of the player's own Google Drive that only this game can open. There is no server
to run. Google needs to know who made the game, so these steps have to be done once, with your account.

## 1. A project and a consent screen

1. Open <https://console.cloud.google.com/> and create a project.
2. Under **APIs & Services > Library**, find **Google Drive API** and press **Enable**.
3. Open **Google Auth Platform**. Give the app a name and a support address, and choose **External**.
4. Under **Data Access**, add this scope and nothing else:
   `https://www.googleapis.com/auth/drive.appdata`. Google lists it as non-sensitive.
5. Under **Audience**, press **Publish app** when you are ready for real use. While the status is
   **Testing**, only test users you add can sign in, and Google signs them out after seven days.
   To have the app's name and logo shown on the sign-in page, Google asks you to submit the app's
   branding for verification.

## 2. One client for each kind of device

All of them go in the same project, under **Clients > Create client**. That is what makes them share a save.

| Build | Client type | What to enter | What to copy |
|---|---|---|---|
| Windows, Linux | Desktop app | a name | client ID and client secret into `[desktop]` |
| Android | Android | package `com.tickerton.game` and the SHA-1 of your signing key | nothing |
| Web | Web application | the address you serve the game from, as an authorised JavaScript origin | client ID into `[web]` |

Copy `google.cfg.example` to `google.cfg`, fill it in and export the game again. For a finished Windows or
Linux build you can put `google.cfg` beside the program instead. `google.cfg` is kept out of git.

Google does not treat a desktop app's client secret as confidential, because anyone can take it out of the
program. Do not reuse it for anything else.

### The Android signing key

Android ties sign-in to the key the app was signed with. Make one and keep it safe: updates have to be
signed with the same key.

    keytool -genkeypair -v -keystore tickerton.keystore -alias tickerton -keyalg RSA -keysize 2048 -validity 10000
    keytool -list -v -keystore tickerton.keystore -alias tickerton

The second command prints the SHA-1. If you publish through Google Play with Play App Signing, use the
SHA-1 shown in the Play Console instead.

## How two devices are joined

- XP is counted per device and added up. Lessons, best scores and finished quests are combined.
- Each market account, and the season in the practice town, comes from the device that played it last.
- Sound, colours and other settings stay with each device.
- "Erase all progress" while signed in also erases the copy in Drive and, when they next sync, the other
  devices.
- Signing out only affects the device you are on. To withdraw the game's access altogether, use
  <https://myaccount.google.com/connections>.

"Last" is judged by each device's own clock, so a device with the wrong date can win when it should not.

## What has been tested

The whole exchange is tested against a stand-in for Google (`tests/fake_google.py`), and the Drive requests
were checked against Google's published API definition. Signing in with a real Google account has to be
tried once the clients above exist.
