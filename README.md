# Middle-click autoscroll for ONLYOFFICE Document Editor (unofficial)

Middle-click on the page, move the mouse, and the document scrolls on its own, like autoscroll in web browsers and Word.

> This is an independent community add-on. It is not made or endorsed by ONLYOFFICE.

## Using it

There are two ways to use it, and you can mix them.

**Click mode**
1. Middle-click (press the scroll wheel) on the document page. A small round anchor icon appears where you clicked.
2. Move the mouse away from the anchor. The page scrolls in that direction.
3. Click, press Esc or any key, or turn the mouse wheel to stop.

**Hold mode**
1. Press and hold the middle button on the page.
2. Move the mouse while holding. The page scrolls.
3. Release the button to stop.

**Speed:** the farther the mouse is from the anchor, the faster the page scrolls. Close to the anchor (about 12 pixels), nothing moves, so you can rest the mouse there. Moving above the anchor scrolls up, below scrolls down, and to the sides scrolls sideways if the page is wider than the window.

| To do this | Do this |
|---|---|
| Start | Middle-click on the page |
| Scroll down / up | Move the mouse below / above the anchor |
| Scroll faster | Move the mouse farther from the anchor |
| Pause | Move the mouse back next to the anchor |
| Stop | Click, press Esc or any key, or use the mouse wheel |

The stopping click is not passed on to the document, so it won't move your text cursor. Middle-clicks on scrollbars, rulers and the ribbon are ignored.

## How it works

ONLYOFFICE's editor runs as a web page inside the desktop app. This add-on is one small JavaScript file that the page loads, so it needs no changes to the app itself.

1. **It watches for a middle-click** on the document area. When one happens, it keeps the click away from the editor and shows the anchor icon.
2. **It measures where the mouse is** relative to the anchor, many times per second, and turns the distance into a speed. The speed grows steadily with distance, up to a maximum.
3. **It sends the editor scroll events.** Many times per second it sends the editor the same kind of event a mouse wheel produces, worth the right number of pixels. The editor does the actual scrolling with its own code, so it behaves as if you were turning the wheel.
4. **It stops** when you click, press a key, use the wheel, or switch to another window.

Why wheel events? The editor's internal scrolling functions have scrambled names in the shipped app, so they can't be reliably called from outside. Its wheel handling is a stable, public entry point. If the editor ever ignores the events, autoscroll stops and shows a short message instead of failing silently.

## Requirements

- Linux
- ONLYOFFICE Desktop Editors installed as a **Flatpak** (`org.onlyoffice.desktopeditors`)
- Document editor only (not spreadsheets, presentations or PDFs)
- Tested by the author on version **10.0.0**, x86_64

## Install

1. Download `onlyoffice-autoscroll.sh`.
2. Close ONLYOFFICE completely.
3. In a terminal, go to the folder with the file (usually `cd ~/Downloads`) and run:

   ```bash
   sudo bash onlyoffice-autoscroll.sh
   ```

4. Open a document and middle-click on the page.

If you installed ONLYOFFICE only for your own user (`flatpak install --user`), run the command without `sudo`.

## Remove

Close ONLYOFFICE, then run:

```bash
sudo bash onlyoffice-autoscroll.sh remove
```

## After an ONLYOFFICE update

An update removes the add-on. Run the install command again. A newer ONLYOFFICE version may also stop it working.

## What the script changes

Inside the installed app's Document editor folder, it:

- adds one file, `autoscroll.js`
- adds one line to `index.html` (and `index_loader.html` if present) to load it

`remove` takes that line out again and deletes the file, leaving the pages as they were. The script itself downloads nothing. Please read it before running it, as you should with any script that uses `sudo`.

It is independent of the author's other ONLYOFFICE add-ons (mini toolbar, ribbon tab scrolling): you can install any of them, or all.

## Limits

- While it is installed, a middle-click on the page starts autoscroll instead of doing anything else
- The speed is tuned by feel, and can be changed in the script
- Other install types (deb, rpm, Snap, AppImage) are untested

## Problems

Open an issue and include your ONLYOFFICE version (`flatpak info org.onlyoffice.desktopeditors`), your Linux distribution, and what happened. A message like "the editor did not respond to scrolling" is useful to include.

## Credits and license

The code was written with Claude, an AI model made by Anthropic.

Licensed under the [GNU AGPL v3.0](LICENSE). Provided as is, without warranty.
