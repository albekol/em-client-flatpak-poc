## IMPORTANT – Legal Disclaimer

This project is an unofficial proof of concept intended solely
to demonstrate the technical feasibility of running eM Client
on Linux using Wine and Flatpak.

The resulting Flatpak contains proprietary software and other
copyrighted components. Redistribution of the generated Flatpak
is not permitted without prior authorization from the respective
rights holders.

This project does not grant any additional rights or licenses
to third-party software. All applicable license terms and
copyright restrictions remain in effect.

**USE ENTIRELY AT YOUR OWN RISK.**

---

# eM Client for Linux – Flatpak Proof of Concept

An unofficial proof of concept for running eM Client 10.4.5674 on Linux using Wine and Flatpak.

The goal of this project is to demonstrate that eM Client can run on Linux without maintaining a separate native Linux codebase.

## Installation & User Guide

Clone this repository and run the automated build script:

```bash
git clone https://github.com/albekol/em-client-flatpak-poc.git
cd em-client-flatpak-poc && ./build.sh
```

The builder automatically handles dependencies, downloads the
original eM Client installer, applies compatibility patches,
prepares fonts, extracts application icons and builds the Flatpak.

Two installation options are available:

- **[a] Make Flatpak (proof of concept) and install**
- **[b] Install directly (quicker)**

Both installation methods should work equally well.

Creating a complete Flatpak bundle takes considerably longer,
but you can reuse the resulting .flatpak file on your other
Linux machines without rebuilding the application.

You can also install the generated .flatpak file using KDE
Discover or your preferred Flatpak-compatible software installer.

The Flatpak was built and tested on Fedora Linux 45, but
should run on any Linux distribution supporting Flatpak.

Once installed, eM Client can be launched from your desktop
application menu or by running:

```bash
flatpak run com.emclient.Wine
```

## Advanced Information (Not for Users)

### Development builds without installation

To build without replacing the currently installed application:

```bash
./build.sh --bundle --no-install
```

To build without creating a portable bundle:

```bash
./build.sh --direct --no-install
```

Required build dependencies may still be installed.

## Current Status

The proof of concept has been successfully tested on:

- **Distribution:** Fedora Linux 45
- **Desktop environment:** KDE Plasma
- **Window manager:** KWin
- **Architecture:** x86_64
- **Wine version:** 11.0
- **Flatpak runtime:** Freedesktop Platform 25.08

Other Linux distributions and desktop environments have not
yet been tested. Feedback from users of other environments
is particularly welcome.

During our testing, the following features worked:

- IMAP email accounts
- Local calendar
- iCalendar (iCal)
- Contacts
- HTML email rendering
- Email composition and formatting
- Application settings
- Font rendering
- Desktop integration
- Regular desktop PRO purchase dialog
- Successful activation using a valid eM Client PRO license
- Permanent suppression of automatic application update notifications
- Update protection successfully tested in the running Flatpak environment

## Known Limitations

Opening an individual email for the first time may be noticeably slower than under Windows. Subsequent openings of the same email are significantly faster.

Apart from this performance issue, we did not encounter any further problems during our latest tests. However, comprehensive regression testing has not yet been performed.

Automatic application update notifications are intentionally
suppressed to prevent accidental installation of Windows updates
that could overwrite the compatibility patches.

Future eM Client releases, including security updates, require
updated and compatibility-tested Flatpak builds.

## Technical Findings

### 1. Wine and Flatpak Environment

The proof of concept uses:

- Wine 11.0
- WineHQ Flatpak BaseApp (stable-25.08)
- Freedesktop Platform 25.08
- eM Client 10.4.5674
- 32-bit compatibility libraries within an x86_64 Flatpak

The original eM Client installation already contains its own
.NET 8 runtime. No additional Windows .NET installation is required.

The native Linux .NET SDK was used during patch development
but is not required by the final Flatpak.

### 2. Font Rendering and HTML Display

Initially, HTML email rendering and text formatting did not
work correctly. The Wine prefix lacked the required Windows
fonts and corresponding registry entries.

Installing the fonts alone was not sufficient.

The solution consists of:

- Installing the required TrueType fonts into the Wine prefix.
- Registering the fonts under:
  `HKLM\Software\Microsoft\Windows NT\CurrentVersion\Fonts`
- Configuring font fallback under:
  `HKLM\Software\Microsoft\Windows NT\CurrentVersion\FontLink\SystemLink`
- Configuring Segoe UI and Tahoma font fallback.
- Updating the Wine prefix after importing the registry entries.

The original font registration helper was replaced with a
direct registry import, eliminating the need for an additional
.NET-based helper application.

After these changes, HTML email rendering, font display and
editor formatting worked correctly in our tests.

### 3. Windows 8.1 versus Windows 10

Running eM Client in Windows 10 compatibility mode initially
caused a crash when opening the general application settings.

Switching Wine to Windows 8.1 avoided this particular crash,
but introduced other problems with rendering and application
behaviour.

It also caused eM Client to use a different application data
directory.

Windows 10 mode:

    AppData/Roaming/eM Client for Microsoft Store

Windows 8.1 mode:

    AppData/Roaming/eM Client

Switching between these modes can therefore make existing
accounts and settings appear to be missing, even though the
original data directory still exists.

The final Flatpak deliberately uses Windows 10 mode.

The Windows version is configured through the Wine registry:

    HKCU\Software\Wine
    Version = win10

### 4. Settings Menu Crash and Windows Store API

The settings crash was traced to an unsupported Windows
Runtime API used to determine whether eM Client is registered
to launch automatically at system startup.

The exception was:

    System.Runtime.InteropServices.COMException
    0x80040111 (CLASS_E_CLASSNOTAVAILABLE)

The relevant call sequence was:

    ControlSettingsGeneral.LoadSettings()
    Integration.IsRegisteredRunAtStartup()
    MicrosoftStoreAPI.IsRegisteredRunAtStartup()
    Windows.ApplicationModel.StartupTask.GetAsync()
    WinRT.ActivationFactory.Get()

The application attempted to use the Windows Store StartupTask
API, which was unavailable in our Wine environment.

At this stage, rather than globally disabling Microsoft Store detection,
we implemented a narrowly targeted IL patch using Mono.Cecil.

The patch modifies three methods in MailClient.Utils.Integration:

- IsRegisteredRunAtStartup()
- RegisterRunAtStartup()
- UnregisterRunAtStartup()

Within these methods, the Microsoft Store-specific branch
is bypassed, allowing the existing registry-based Windows
startup implementation to be used instead.

This specific startup-related IL patch does not change
global Microsoft Store detection or licensing logic.
A separate Wine-level workaround was subsequently introduced,
as documented in section 10.

After applying the patch, the general settings menu opened
without crashing in Windows 10 mode.

Native Linux desktop autostart integration has not yet been
implemented or tested.

### 5. Chromium Embedded Framework (CEF)

Inspection of the bundled libcef.dll revealed the following
embedded version string:

    73.0.0-em-3683.1959+g59fffa2+chromium-73.0.3683.75

This identifies a Chromium 73-based CEF build, originally
dating back to 2019.

The custom build identifier suggests an eM Client-specific
CEF build. We have not established whether subsequent
security fixes have been backported.

Inspection of the application code also revealed several
browser configuration settings:

- GPU acceleration is explicitly disabled.
- The CEF sandbox is disabled.
- The multi-threaded CEF message loop is disabled.
- The disable-web-security command-line switch is present.

These findings are relevant to both performance and security.
Their precise impact on email rendering has not been fully
established.

### 6. Email Rendering Performance Investigation

Opening an individual email for the first time typically
required approximately 2-5 seconds in our test environment.

Opening the same email again was considerably faster,
typically around 80-130 milliseconds.

The delay was not limited to the first email opened after
application startup. It could also occur when opening other
previously unopened emails.

We investigated several possible causes:

- GPU acceleration and software rendering.
- Vulkan and DXVK.
- CEF browser initialization.
- CEF message loop configuration.
- Browser navigation and document loading events.
- Internal message protocol handlers.
- Email display information generation.
- Potential external resource loading and DNS delays.

Temporary instrumentation was added to several managed
application methods to measure execution times.

The instrumented synchronous methods generally completed
quickly. Larger delays appeared between browser-related
events, suggesting that asynchronous browser processing,
navigation, resource loading or inter-process communication
may contribute to the observed behaviour.

Enabling GPU acceleration and changing the CEF message loop
configuration did not resolve the problem in our tests.

We did not establish a definitive root cause.

### 7. Potential CEF Modernization

We also briefly investigated replacing the existing Chromium
Embedded Framework with a newer version.

However, eM Client uses customized CefGlue assemblies and
CEF integration code. Updating libcef.dll alone would not
be sufficient because of potential API and ABI incompatibilities.

A newer CEF integration would require additional development
and compatibility testing.

We decided not to pursue this further within the scope of
this proof of concept.

### 8. Final Build Configuration

All experimental GPU, message loop and performance
instrumentation patches were excluded from the final build.

The final Flatpak retains:

- Grover's Wine compatibility patches.
- Wine DLL override correcting Microsoft Store detection.
- Registration of the required helper assembly in the .NET dependency manifest.
- Our additional settings and startup API compatibility patch.
- Our permanent update snooze patch protecting the patched application
  against accidental in-application updates.
- Windows 10 compatibility mode.
- Font installation and registry configuration.
- The original eM Client runtime and CEF components.
- Restricted Flatpak filesystem permissions.

No personal email accounts, credentials, email databases
or existing Wine prefixes are included.

A new Wine prefix is initialized locally when the application
is launched for the first time.

The objective was to demonstrate a functional Linux deployment
of eM Client, rather than to modify or modernize its internal
browser engine.

Further performance optimization and CEF modernization are
outside the current scope of this project.

### 9. Window Decoration Compatibility (KDE / KWin)

When maximizing eM Client under KDE Plasma, the native window
title bar covered parts of the application's own interface,
including the search field.

Inspection of the X11 window properties showed that Wine
requested native window decorations through _MOTIF_WM_HINTS.

Manually modifying these X11 properties did not resolve
the issue. Disabling window decorations through a KDE
window rule worked, but required desktop-specific configuration.

The final solution is an application-specific Wine registry entry:

    HKCU\Software\Wine\AppDefaults\MailClient.exe\X11 Driver
    Decorated = N (REG_SZ)

This prevents the unwanted native window decoration without
disabling window management entirely.

The setting is automatically applied by the Flatpak launcher.
No manual KDE configuration is required.

### 10. Microsoft Store Detection and License Activation

Independent C# testing revealed inconsistent Windows package
identity results under Wine 11.0:

- GetCurrentPackageFullName() returned 15700 (no package identity).
- Windows.ApplicationModel.Package.Current nevertheless
  returned a valid package object (S_OK).

Consequently, eM Client could incorrectly identify itself as
a Microsoft Store installation.

The following Wine DLL override resolved this issue in testing:

```bash
export WINEDLLOVERRIDES="winemenubuilder.exe=d;windows.applicationmodel=d"
```

The regular desktop licensing interface became available.

A separate assembly resolution error occurred during activation.
The required community helper assembly was present, but its
entry in MailClient.deps.json was missing.

Applying Grover's original dependency manifest correction
resolved the assembly loading error.

Regular PRO license activation using a valid existing license
was subsequently completed successfully.

Both compatibility fixes have been incorporated into
the automated build process.

Successful activation using a genuine eM Client PRO license
has been verified in the running Flatpak environment.

The regular desktop purchase dialog was also successfully opened.
A complete purchase transaction has not been verified.

Existing activated Wine prefixes and application profiles should
be preserved when rebuilding or updating the Flatpak.

Rebuilding the Flatpak does not automatically refresh the
application files inside an already initialized Wine prefix.

All original licensing requirements and restrictions remain
applicable. This project is not intended to bypass any
licensing mechanism.

Comprehensive regression testing is still pending.

Whether the earlier startup API patch is redundant after
introducing the DLL override remains to be investigated.

### 11. Application Update Protection

The built-in eM Client update mechanism presents a potential
problem for the Flatpak deployment.

Installing a regular Windows application update could overwrite
the patched application assemblies and render the Flatpak
partially or completely unusable.

Rather than disabling the entire update infrastructure,
we implemented a narrowly targeted IL patch using Mono.Cecil.

The patch modifies the following method:

    MailClient.Program.StartupVersionCheck()

The original implementation determines whether the automatic
update check should run silently based on the configured
update postponement date (UpdatesPostponedUntil).

The patch replaces a single IL instruction:

    Original: ldloc.s V_7
    Patched:  ldc.i4.1

As a result, automatic startup update checks always run
with the silent parameter set to true.

This effectively implements a permanent update snooze
for automatic startup update notifications.

The advantages of this approach are:

- Automatic startup update notifications are suppressed.
- Accidental installation of incompatible updates is prevented
  through the suppressed automatic update dialog.
- Communication with the update server remains enabled.
- The manual update check implementation remains unchanged.
- No additional modifications to licensing logic are required.
- No external update server blocking is required.

The patch was successfully tested in an isolated Wine prefix
and subsequently in the running Flatpak environment.

It is distributed as a separate BSDiff patch:

    patches/MailClient.UpdateSnooze.bsdiff

The automated builder applies this patch after verifying
the previously patched application assemblies.

Separate SHA256 checksums verify the input and output DLLs.

This approach is not a complete technical prohibition of
all possible application updates. Users should not manually
install Windows application updates within the Flatpak.

Future eM Client versions should be delivered through updated
Flatpak builds after compatibility testing.

## Disclaimer

This project is an experimental, unofficial proof of concept and is not affiliated with, endorsed by or supported by eM Client.

**USE ENTIRELY AT YOUR OWN RISK.**

No guarantees are made regarding functionality, stability, security or data integrity. Always back up your email data before using experimental software.

The application contains an older Chromium Embedded Framework (CEF). Flatpak isolation does not eliminate all potential security risks associated with outdated browser components.

All third-party software remains subject to its respective licensing terms.

## Credits

Special thanks to **Grover (Chinchilla Software)** for his excellent eM Client Wine compatibility patches.

This proof of concept would not have been possible without his work.

Original project:
https://github.com/Chinchilla-Software-Com/em-client-wine-port

Additional thanks to:

- The WineHQ community
- The Flatpak and Flathub communities
- Colin Percival, creator of BSDiff

## Feedback and Contributions

Feedback, bug reports, testing and contributions are welcome.

The ultimate goal is to demonstrate a practical way of bringing eM Client to Linux with minimal additional development and maintenance effort.
