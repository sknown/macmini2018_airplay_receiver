# Reverse-engineering notes — AirPlay Receiver on Macmini8,1 (macOS 14.8.3, 23J220)

All addresses are from the x86_64h dyld shared cache on this machine and are
given as offsets/roles rather than fixed addresses where possible.

## 1. ControlCenter gate

`/System/Library/CoreServices/ControlCenter.app/Contents/MacOS/ControlCenter`

- Calls `-[APRKStreamRenderingManager isAirPlayReceiverSupported]` in two places.
- If false, logs:
  `disabled due to system not supporting AirPlayReceiver`
  (string at file offset `0x4e5ec0`; call site ~`0x438c94` / compare ~`0x438ca5`,
  log branch ~`0x438e85`).
- Earlier checks in the same routine read:
  - `AirPlayReceiverPreferences.receiverEnabled` (domain `com.apple.airplay`)
  - `AirPlayReceiverSecurityPreferences.receiverEnabled` (domain `com.apple.airplay.security`)
  - a console-session flag
  - `isAirPlayReceiverSupported`
  - `AirPlayReceiverPreferences.advertising`
- `ControlCenter` entitlements include `com.apple.airplay.receiverservices`,
  `com.apple.airplay.receiver.mediaremote.services`,
  `com.apple.airplay.allows-set-advertising-access-mode`.

## 2. AirPlayReceiverKit check

`/System/Library/PrivateFrameworks/AirPlayReceiverKit.framework/Versions/A/AirPlayReceiverKit`

`-[APRKStreamRenderingManager isAirPlayReceiverSupported]` (method IMP offset
`0x...`, lazy-initialized once):

```
if (APSIsVirtualMachine())
    result = _IsAppleInternalBuild();       // CoreUtils, false on retail
else
    result = APSSystemSupportsWiFiUDM();    // AirPlaySupport
```

`APSIsVirtualMachine()` reads `kern.hv_vmm_present` (and a defaults override
`useWiFiAndAWDLOnVirtualMachine`). On this Mac `kern.hv_vmm_present = 0`, so
the result is exactly `APSSystemSupportsWiFiUDM()`.

Related exports in AirPlayReceiverKit: `systemSupportsWiFiUDM`,
`startReceiverServer`, `startReceiverServerWithSupportedRenderingModes:`,
`stopReceiverServer`.

## 3. AirPlaySupport model blacklist

`/System/Library/PrivateFrameworks/AirPlaySupport.framework/Versions/A/AirPlaySupport`

`APSSystemSupportsWiFiUDM()`:

1. Reads `hw.model` (buffer compare against a 43-entry array of C strings).
2. If the model is in the array, sets the cached "in list" flag and returns
   `!cached` = **false**.
3. Logs `Device has Wifi Unified Driver Model (UDM): %s`.

The 43 models (exact order in the binary):

```
iMac13,1 iMac13,2 iMac13,3 iMac14,1 iMac14,2 iMac14,3 iMac14,4
iMac15,1 iMac16,1 iMac16,2 iMac17,1 iMac18,1 iMac18,2 iMac18,3
MacBook8,1
MacBookAir5,1 MacBookAir5,2 MacBookAir6,1 MacBookAir6,2 MacBookAir7,1 MacBookAir7,2
MacBookPro9,1 MacBookPro9,2 MacBookPro10,1 MacBookPro10,2
MacBookPro11,1 MacBookPro11,2 MacBookPro11,3 MacBookPro11,4 MacBookPro11,5
MacBookPro12,1 MacBookPro13,1 MacBookPro13,2 MacBookPro13,3
MacBookPro14,1 MacBookPro14,2 MacBookPro14,3
Macmini6,1 Macmini6,2 Macmini7,1 Macmini8,1
MacPro5,1 MacPro6,1
```

The string block starts with `p2pAllow\0` followed by the list:
`iMac17,1 ... MacBookPro14,3\0Macmini8,1\0...` (strings at cache file
`dyld_shared_cache_x86_64h.01`, offset ~210562491; `Macmini8,1` at 210562617).
This is the same list used by FeatureUnlock's "AirPlay to Mac unlock" model set.

`APSSystemSupportsWiFiUDM` itself has no prefs override; it only checks the
model list. Therefore setting `com.apple.airplay` defaults alone cannot enable
the feature.

## 4. Why FeatureUnlock works

`acidanthera/FeatureUnlock` 1.1.8 (Lilu plugin):

- Detects `model_is_Macmini_2018` → `host_needs_airplay_to_mac_patch = true`.
- On macOS >= Monterey hooks `_cs_validate_page` and patches the dyld shared
  cache page containing `AirPlaySupport`'s model array:
  `kMacModelAirplayExtendedOriginal` → `kMacModelAirplayExtendedPatched`
  (replaces `Mac` → `Nac` in the model strings, so `Macmini8,1` no longer matches).
  The pattern exists in 14.8.3 and was verified in the cache.
- `kAirPlayVmmOriginal` (`p2pAllow\0kern.hv_vmm_present`) is for older layouts;
  on 14.8.3 `p2pAllow` is adjacent to the model list, and on a non-VM host
  (`kern.hv_vmm_present=0`) the VMM patch is not needed.
- After the patch `APSSystemSupportsWiFiUDM()` returns true →
  `isAirPlayReceiverSupported` returns 1 → `ControlCenter` starts the receiver.

## 5. OpenCore setup used

- OpenCore 1.0.8 RELEASE, Lilu 1.7.2, FeatureUnlock 1.1.8.
- Config derives from the OpenCore-Legacy-Patcher real-Mac template
  (`payloads/Config/config.plist`), with:
  - `Kernel/Add`: only `Lilu.kext` and `FeatureUnlock.kext` enabled.
  - `Kernel/Quirks/DisableLinkeditJettison = true`.
  - `Booter/Patch`: `Patch SkipLogo` enabled.
  - NVRAM boot-args `keepsyms=1 debug=0x100 -v -lilubetaall`;
    `csr-active-config = 03 08 00 00` (0x803).
  - `Misc/Security/SecureBootModel = Disabled`.
  - `Misc/Debug/Target = 0x43` (enable + console + file; log written as
    `opencore-YYYY-MM-DD-HHMMSS.txt` in the EFI volume root),
    `DisableWatchDog = true`.
  - `Misc/Boot`: Builtin picker, Timeout 5, `LauncherOption = Disabled`.
  - `PlatformInfo`: pass-through real SMBIOS (`Automatic=false`,
    `UpdateSMBIOS=false`).

## 6. T2 / boot notes from the test machine

- T2 (Macmini8,1) Startup Security had to be set to **No Security** and
  **Allow booting from external or removable media** in recoveryOS.
- Normal macOS with SIP enabled: `bless --setBoot` and `bless --nextonly` both
  failed to write boot NVRAM: `Could not set boot device property: 0xe00002e2`.
- recoveryOS Terminal (`Cmd+R` → Utilities → Terminal, root) ran
  `bless --mount /Volumes/EFI --file /Volumes/EFI/EFI/BOOT/BOOTx64.efi --setBoot --nextonly --verbose`
  successfully; next boot showed the OpenCore picker; selecting Macintosh HD
  booted through OpenCore.
- Startup Manager (hold Option) was black on this display over HDMI in early
  attempts; the recoveryOS `bless` one-shot route was used instead.
- After booting through OpenCore:
  - `csrutil status` → `unknown (Custom Configuration)` (0x803)
  - `kextstat` → Lilu + FeatureUnlock loaded
  - probe → `supported=1`
  - ControlCenter → `Receiver server started successfully`, TCP 7000/5000,
    Bonjour `wei的Mac mini._airplay._tcp.local.`

## 7. Other dead ends

- Writing `recovery-boot-mode=unused` via `nvram` in normal macOS:
  `(iokit/common) not permitted` on T2.
- Starting `APRKStreamRenderingManager.startReceiverServer` from an ad-hoc
  unsigned tool: logs "Receiver server started successfully" but no ports /
  Bonjour; fails with `errSecMissingEntitlement` for pairing identity,
  `com.apple.private.corewifi-xpc` / `com.apple.airplay.receiver.mediaremote.services`
  are denied. ControlCenter's entitlements are required.
- `com.apple.airplay` defaults alone do not bypass the support check.
