# Keybooth — MacBook autotune

Sing through the MacBook microphone and hear the tuned voice on the MacBook speakers. Speakers mode turns on browser echo cancellation, a noise gate, a limiter, and a howl duck so the speakers do not feed back into the mic.

## Run

Microphone access needs `localhost` or HTTPS. From this folder:

```bash
python3 -m http.server 8765 --bind 127.0.0.1
```

Open [http://127.0.0.1:8765](http://127.0.0.1:8765) in Safari or Chrome, press **Start singing**, and allow the microphone.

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
