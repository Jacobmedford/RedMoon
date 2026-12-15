# RedMoon

*Your screen, after dark.*

Dim your screens and shift them from warm amber to deep red from a single crescent in the Mac menu bar. Set each monitor independently. Right-click the crescent to get your original colors back.

**[Download RedMoon 1.0.2 for Apple silicon](https://github.com/Jacobmedford/RedMoon/releases/download/v1.0.2/RedMoon-1.0.2-arm64.dmg)** · [Release and checksum](https://github.com/Jacobmedford/RedMoon/releases/tag/v1.0.2)

**Preview for macOS 13 or later.** This download is ad hoc signed and has no Apple notarization. Gatekeeper rejected it in our assessment. If macOS blocks it, [build from source](#build-and-test) with Xcode installed.
 No network service, screen recording or accessibility access is required.

## Install and use

Upgrading from 1.0.1 or earlier? Turn off Open at login in the previous app and quit it before opening RedMoon. Saved display profiles import on first launch. Enable Open at login again in RedMoon if desired.

1. Open the DMG and drag RedMoon to Applications. Eject the image and open the installed app. This build is ad hoc signed and has no Apple notarization. Gatekeeper may block a downloaded copy. Building from reviewed source is an alternative.
2. Click the crescent in the menu bar. Filtering starts **off** every time. Choose a display by name and use the small switch to include or exclude it. New displays default to included.
3. Set dimming and warmth independently. The four presets affect warmth alone. Turn on the large top switch to apply the saved settings across included displays. Each display remembers its levels, inclusion and overlay preference by display UUID.
4. **Right-click or Option-click the crescent to restore all displays immediately.** Restore (Command-R in the popover) does the same. The power button quits and restores. Open at login is optional and may require approval in System Settings under Login Items.

## Display behavior

RGB mode reads the current Core Graphics transfer tables, scales each channel from that baseline and checks the result by reading it back. Maximum warmth retains red, takes green to 3% and blue to zero before dimming. Maximum dimming retains 28% of the channel scale. These values describe digital gains, not measured brightness or hardware backlight changes.

Unavailable, rejected or mismatched tables trigger a click-through overlay. The mode appears below the sliders. Select Force overlay if a display reports success without changing visibly. Overlay approximates warmth with a translucent tint and cannot isolate red. It can appear in screen captures and may miss system UI, protected video or some fullscreen windows.

Hotplug and wake trigger a new display scan. Mirrored displays may share a single output. Docks and virtual displays may change identity. HDR, True Tone, Night Shift, color profiles and other gamma utilities may change or override the result. Avoid simultaneous color utilities. Color-sensitive work should use restored settings.

Normal exit and handled termination signals restore captured tables. If a restore cannot be verified, RedMoon requests a system-wide ColorSync reset, which may affect other displays. Force Quit, a crash or unplugging a monitor can prevent restoration. If colors remain altered, log out and back in after saving your work.

## Build and test

Use a recent Xcode or Command Line Tools installation with Swift 6 and the macOS SDK. No dependencies.

```sh
./scripts/build.sh
./scripts/build.sh --dmg
(cd dist && shasum -a 256 -c *.sha256)
```

Both builds run the filter and simulated hardware tests. The script prints the app path in a fresh directory under .build. The second command also produces a compressed, verified disk image and checksum in dist for the host architecture. Move existing release files aside before rebuilding the same version.

## Uninstall

Turn off Open at login, quit using the power button, then move RedMoon from Applications to Trash. To also remove saved settings, move ~/Library/Preferences/com.jacobmedford.RedMoon.plist to Trash while the app is closed.
