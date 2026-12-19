# eM Client for Linux – Flatpak Proof of Concept

An unofficial proof of concept for running eM Client 10.4.5674 on Linux using Wine and Flatpak.

The goal of this project is to demonstrate that eM Client can run on Linux without maintaining a separate native Linux codebase.

## Installation

Clone this repository and run the automated build script:

```bash
git clone https://github.com/albekol/em-client-flatpak-poc.git
cd em-client-flatpak-poc && ./build.sh
```

The builder automatically handles dependencies, downloads the original eM Client installer, applies compatibility patches, prepares fonts, extracts application icons and builds the Flatpak.

Two installation options are available:

- **[a] Make Flatpak (proof of concept) and install**
- **[b] Install directly (quicker)**

Once installed, eM Client can be launched from your desktop application menu or by running:

```bash
flatpak run com.emclient.Wine
```

## Current Status

The proof of concept has been successfully tested on Fedora 45.

During our testing, the following features worked:

- IMAP email accounts
- HTML email rendering
- Email composition and formatting
- Application settings
- Font rendering
- Desktop integration

## Known Limitations

Opening an individual email for the first time may be noticeably slower than under Windows. Subsequent openings of the same email are significantly faster.

Apart from this performance issue, we did not encounter any further problems during our latest tests. However, comprehensive regression testing has not yet been performed.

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
