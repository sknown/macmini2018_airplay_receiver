# Macmini8,1 AirPlay Receiver Unlock

Enable Apple's native **AirPlay Receiver** (AirPlay to Mac) on a Mac mini 2018
(`Macmini8,1`, Intel Coffee Lake + Apple T2, macOS 14.8.3 Sonoma) that Apple
officially excludes from the feature.

The system files, sealed system volume and firmware are **not** modified.
FeatureUnlock patches the in-memory `dyld_shared_cache` at boot via Lilu.

## Why Apple blocks it

1. `ControlCenter` hosts the receiver. Before starting it, it calls
   `-[APRKStreamRenderingManager isAirPlayReceiverSupported]` and refuses with
   `disabled due to system not supporting AirPlayReceiver` when it returns false.
2. `AirPlayReceiverKit`'s `isAirPlayReceiverSupported` returns
   `APSSystemSupportsWiFiUDM()` on non-VM systems (on a VM it returns
   `_IsAppleInternalBuild()`).
3. `APSSystemSupportsWiFiUDM()` compares `hw.model` against a hard-coded list of
   43 older Intel models (the "no WiFi UDM" list). `Macmini8,1` is in it, so it
   returns `false`.

That 43-model list is identical to the community FeatureUnlock "AirPlay to Mac"
unlock list. See [docs/findings.md](docs/findings.md) for the full RE notes.

## What is in this repo

- `efi/config.plist` — OpenCore config used on the test machine
  (OpenCore 1.0.8, Lilu 1.7.2, FeatureUnlock 1.1.8).
  - Enables `Lilu.kext` + `FeatureUnlock.kext`, `DisableLinkeditJettison=true`.
  - Boot args: `keepsyms=1 debug=0x100 -v -lilubetaall`.
  - `csr-active-config=03080000` (SIP lowered), `SecureBootModel=Disabled`.
  - `Booter/Patch` `Patch SkipLogo`, `Misc/Debug/Target=0x43` (console + file
    log to EFI volume root), `DisableWatchDog=true`.
  - `Misc/Boot/PickerMode=Builtin`, `LauncherOption=Disabled`.
- `scripts/build_efi.sh` — downloads official OpenCore/Lilu/FeatureUnlock
  releases and assembles a bootable `EFI/` folder.
- `scripts/prep_bless.sh` — run **from recoveryOS Terminal** to copy EFI to a
  USB ESP and `bless --nextonly` it (one-shot boot).
- `scripts/aprk_probe.m` — small runtime probe that prints
  `isAirPlayReceiverSupported` (`supported=0/1`).
- `video-tools/` — Swift helpers used to inspect/merge the Recordly recordings
  and render the video cover.
- `docs/findings.md` — reverse-engineering notes.

## Build & use

```bash
# 1. Build EFI (needs network; downloads official releases)
bash scripts/build_efi.sh            # -> build/EFI

# 2. Prepare a USB stick with GPT + FAT32 EFI partition (209.7 MB) as diskXs1.

# 3. T2 prerequisites (recoveryOS, Cmd+R):
#    Utilities > Startup Security Utility
#    - Secure Boot: No Security
#    - Allow booting from external or removable media: ON

# 4. In recoveryOS Terminal, copy EFI to the USB ESP and set one-shot boot:
#    diskutil list
#    diskutil mount diskXs1
#    bash /path/to/repo/scripts/prep_bless.sh diskXs1 /path/to/build/EFI
#    (prep_bless.sh mounts diskXs1, copies build/EFI to /Volumes/EFI/EFI and runs
#     bless --nextonly; or run the bless command from the script manually)

# 5. Reboot without holding keys. OpenCore should show its picker.
#    Select Macintosh HD (or wait for the 5 s timeout). Boot with -v.

# 6. Verify after login:
clang -fmodules -framework Foundation -arch x86_64 -o /tmp/aprk_probe scripts/aprk_probe.m
/tmp/aprk_probe               # expected: supported=1 (was 0 on normal boot)
kextstat | grep -iE 'lilu|featureunlock'
```

You can also copy `build/EFI` onto a FAT32 partition and boot via the firmware
Startup Manager (hold Option → EFI Boot) if that screen is visible on your
display. On the test machine the Startup Manager was black over HDMI; entering
recoveryOS (Cmd+R, which did render) and running `bless --nextonly` from its
Terminal worked.

## Verification (observed)

- `aprk_probe` → `supported=1` (was `0` before)
- `kextstat`: `as.vit9696.Lilu 1.7.2` + `com.khronokernel.FeatureUnlock 1.1.8`
- `ControlCenter` log: `AirPlay servers started`, `Receiver server started successfully`,
  `Registered Bonjour wei的Mac mini._airplay._tcp.local.`
- Listening: `ControlCenter` on TCP 7000 and 5000 (IPv4/IPv6)
- `dns-sd -B _airplay._tcp` shows the Mac's own name.

## Caveats

- Requires T2 Startup Security **No Security** + external boot allowed; this is
  a security downgrade. SIP is lowered by the EFI config (`csr-active-config=0x803`).
- `bless --nextonly` is one-shot. A normal reboot returns to internal macOS and
  the receiver is disabled again unless the USB/EFI path is selected again.
  Making it permanent requires installing the EFI to the internal ESP and
  blessing it from recoveryOS, keeping T2 `No Security`.
- `bless` from normal macOS with SIP enabled fails with
  `Could not set boot device property: 0xe00002e2`.
- The device was tested on macOS 14.8.3 (23J220) with OpenCore 1.0.8,
  Lilu 1.7.2, FeatureUnlock 1.1.8. Newer OS versions may need updated kexts and
  may change the byte patterns FeatureUnlock searches for.
- No Apple kexts or OpenCore binaries are redistributed in this repository;
  `scripts/build_efi.sh` downloads them from their official releases.
