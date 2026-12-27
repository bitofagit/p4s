# Keybooth — MacBook autotune

Sing through the MacBook microphone and hear the tuned voice on the MacBook speakers. Speakers mode turns on browser echo cancellation and a light gate so the speakers are less likely to feed back into the mic.

## Run on a MacBook

Microphone access needs `localhost` or HTTPS. The page has to be served on **your** Mac, not opened as a file.

1. Open Terminal.
2. Go to this `autotune` folder.
3. Run:

```bash
chmod +x start-mac.command
./start-mac.command
```

Or double-click `start-mac.command` in Finder.

Safari or Chrome should open [http://127.0.0.1:8765](http://127.0.0.1:8765). Press **Start singing**, allow the microphone, then sing.

If macOS asks whether Terminal or the browser can use the microphone, allow it. In Safari: Settings → Websites → Microphone → allow for localhost.

## Keys

| Input | Result |
| --- | --- |
| `A`–`G` | Major key |
| `Shift` + letter | Sharp major |
| `Control` + letter | Minor |
| `Shift` + `Control` + letter | Sharp minor |
| `Option` | Random key from the long catalog |
| Dropdown | Any catalog key |

On a Mac, Option is the Alt key and Control is Control.
