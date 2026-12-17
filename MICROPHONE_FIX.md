# Microphone not working: what happened and how to fix it yourself

## THE REAL CAUSE (found December 14, 2026): the microphones were MUTED

On December 14, Windows reported **both** microphones (built-in and the Anker
C200 USB webcam) as **muted**. A muted microphone sends pure silence. A brand-new
USB webcam going silent at the same moment proved it was not a broken cable.

- **Who mutes them:** the Lenovo **microphone-mute key, F4** (Lenovo
  "FnHotkeyUtility"). Easy to hit by accident; the next press "fixes it by itself".
- **Watch out:** pressing F4 again un-muted only the *default* microphone. The
  built-in one stayed muted and had to be un-muted separately.

**When the microphone goes silent, do this first:**
1. Press **F4** (or **Fn + F4**).
2. Double-click `scripts\diagnostic_micro.bat`: it now checks **every**
   microphone for mute and offers to un-mute them all.

The sections below (drivers, BIOS, "broken cable") were earlier guesses that
turned out wrong. They are kept for history.

## The quick fix (try this first)

Double-click **`Documents\Jarvis\scripts\diagnostic_micro.bat`**.

It checks the three usual causes, tells you which one it is, opens the right
Windows page when there is something to click, then runs a 5-second voice test.
It never changes any setting by itself.

When the test says **"OK"**, restart Jarvis (double-click `lancer_jarvis.bat`).
Jarvis grabs the microphone when it starts, so if it started while the
microphone was missing, it keeps hearing nothing until you restart it.

---

## What happened on October 16

Symptoms: Claude's dictation said **"No microphone found"**, and Jarvis heard nothing.

**The cause: the built-in microphone ("Microphone Array") was disabled in
Windows' sound settings.** A disabled device doesn't exist for apps, so every
program (Jarvis, Claude, Zoom...) says there is no microphone. Restarting the PC
doesn't change anything, because Windows faithfully reloads a microphone that is
switched off.

The fix was a single click: Settings > Sound > All sound devices >
Microphone Array > **Allow**.

Right after it was turned back on, the microphone sent pure silence for a short
moment, then started working. No key was pressed: it just needed a few seconds
to wake up.

### Why was it disabled?

I couldn't find the exact cause. No driver or Windows update was installed that
day. The most likely explanations, from most to least likely:

1. **A "Don't allow" click by mistake** on that same Settings page (the button
   sits right where people click to test the microphone).
2. **Intel's audio driver glitching at startup.** That morning, part of the Intel
   Smart Sound driver failed to load (it is in Windows' error log at 7:49 AM).
   This driver controls the built-in microphone.
3. **A Lenovo or Intel tool** (Lenovo Vantage, Smart Noise Cancellation) changing
   audio settings.

### Will it happen again?

It might. If it comes back **without you touching anything**, cause 2 or 3 is
the likely one. Then update the audio drivers with **Lenovo Vantage**
(System Update), or from Lenovo's support website for your model.

---

## The 4 cases, and how to fix each one by hand

### 1. "No microphone found" / no input device
The microphone is **disabled** in Windows.
- Settings > System > Sound > scroll down > **All sound devices**
- Under **Input devices**, click **Microphone Array** (it says "Disabled")
- Click **Allow**, top right. **Stay on that page** and don't click anything else.

If "Microphone Array" isn't listed at all:
- **Restart** the PC (Start > Power > **Restart**, not "Shut down").
- If it's still missing: right-click Start > **Device Manager** > *Audio inputs
  and outputs* > right-click **Intel® Smart Sound Technology for Digital
  Microphones** > **Disable device**, then **Enable device**.

### 2. The microphone exists but records nothing (total silence)
- Wait 10 to 20 seconds and try again (just after it is turned back on, it can be silent).
- Press the **crossed-out microphone key** (**F4**, or **Fn + F4**) on the
  keyboard: if its small light is on, the microphone is muted at the hardware
  level and Windows can't see it.
- Settings > Sound > Microphone Array: check that it isn't **muted** and that the
  volume is around 70 to 90%.

### 3. Some apps hear you, but not Jarvis
- Settings > **Privacy & security** > **Microphone**: turn on "Microphone access"
  and "Let desktop apps access your microphone".
- Restart Jarvis.

### 4. Jarvis hears you badly or doesn't understand
- Check your internet connection: transcription goes through OpenAI.
- Check that the OpenAI account still has credit (platform.openai.com > Billing).
- The log `Documents\Jarvis\logs\jarvis.log` shows what Jarvis heard
  (`entendu : ...`) and how long it took.

---

## Conclusion (October 19, end of day)

- **The microphones are not broken.** The built-in mic came back by itself at
  11:26 on October 19 (and on September 30), with nothing repaired.
- **The cause is the Intel "Smart Sound" audio chip**, which sometimes stops
  passing microphone sound (built-in AND Bluetooth) and sends silence instead.
- **Likely reason:** at every startup Windows logs that parts of the Intel audio
  driver are *"not supported in BIOS"*: the BIOS is older than the audio driver.
- **Fix to do once:** Lenovo Vantage > System Update > install everything,
  **especially the BIOS** (PC plugged in), then Restart.
- **When it happens:** run `scripts\diagnostic_micro.bat`; turn Bluetooth off and
  on (or reconnect the JBL); then Restart. It also tends to come back on its own.
- Correction: the JBL test of October 19 that "proved" the earbuds worked was
  wrong. The transcription had invented a sentence from a silent recording.
  Jarvis now refuses to transcribe near-silent audio.

## October 19: built-in microphone silent (earlier notes)

- The built-in microphone sent pure silence even after a full restart **with
  Jarvis not running**, so Jarvis is not the cause.
- The JBL Vibe Beam 2 microphone works. Both go through Intel's Smart Sound
  Technology audio chip, but only the built-in one fails, on and off: the most
  likely culprit is the **Intel Smart Sound driver** for the digital microphones.
- **Workaround in place:** Jarvis now uses the JBL earbuds when they are connected,
  and falls back to the default microphone otherwise
  (`audio.micro: ["JBL Windows WASAPI", null]` in `config.yaml`).
- **Real fix to try:** Lenovo Vantage > System Update > install the audio /
  Intel Smart Sound updates. If none: Device Manager > Audio inputs and outputs >
  right-click "Microphone Array" > **Uninstall device**, then restart: Windows
  reinstalls the driver from scratch.

## Test in progress (since October 19): Jarvis no longer starts with Windows

To check whether Jarvis grabbing the microphone at startup is what breaks it,
its startup shortcut was moved (not deleted) to:

`%USERPROFILE%\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup_desactive\Jarvis.lnk`

While the test runs, start Jarvis yourself when you need it (double-click
`lancer_jarvis.bat`).

**To put it back** (Jarvis starting with Windows again): press Win+R, type
`shell:startup`, press Enter, and move `Jarvis.lnk` from the `Startup_desactive`
folder (one level up) back into that window.

---

## Handy tools in the Jarvis folder

| File | What it does |
|---|---|
| `scripts\diagnostic_micro.bat` | Finds the problem and opens the right page |
| `scripts\test_micro.bat` | 5-second voice test with a live level meter |
| `lancer_jarvis.bat` | Restarts Jarvis |
| `logs\jarvis.log` | What Jarvis heard, answered, and how long it took |
