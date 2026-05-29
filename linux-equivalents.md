# Windows → Linux app mapping

Reference table for filling in the "Linux equivalent" column of `windows-inventory.md`.

**Legend**
- ✅ Native Linux build, identical/near-identical UX
- 🟡 Cross-platform alternative, different UX
- 🟣 Web app — use in browser, no install
- 🔴 Windows VM — no Linux story worth the trouble
- 🎮 Game / gaming-related — Steam Proton handles many; some have anti-cheat blockers

Install methods are noted: `apt`, `snap`, `flatpak` (via Flathub), or direct download.

---

## Browsers

| Windows | Linux | Method |
|---|---|---|
| Google Chrome | ✅ Google Chrome | `wget` Google's .deb, or use Chromium via `apt install chromium-browser` |
| Microsoft Edge | ✅ Microsoft Edge | `wget` MS's .deb (`packages.microsoft.com`) |
| Firefox | ✅ Firefox | `apt install firefox` (Snap by default on 24.04 — use Mozilla's PPA for native) |
| Brave | ✅ Brave | Brave's official .deb repo |

## Code editors / IDEs

| Windows | Linux | Method |
|---|---|---|
| VS Code | ✅ VS Code | Official MS .deb (see `SETUP.md` §4.7) |
| Visual Studio (full IDE) | 🔴 — | No Linux build. Use **JetBrains Rider** for .NET on Linux, or Win11 VM for the actual VS |
| Cursor | ✅ Cursor | `cursor.com` .deb |
| JetBrains IDEs (Rider/IntelliJ/PyCharm/GoLand) | ✅ All native | JetBrains Toolbox: `flatpak install com.jetbrains.JetBrainsToolbox` |
| Sublime Text | ✅ Sublime Text | Sublime's apt repo |
| Notepad++ | 🟡 **Notepadqq** or **gedit** or **kate** | `apt install notepadqq` |

## Communication

| Windows | Linux | Method |
|---|---|---|
| Microsoft Teams (native) | 🟣 PWA in browser | Native Linux client deprecated. Add `teams.microsoft.com` as Chrome PWA |
| Slack | ✅ Slack | `snap install slack` or .deb |
| Discord | ✅ Discord | Discord's .deb, or `flatpak install com.discordapp.Discord` |
| Zoom | ✅ Zoom | `zoom.us/download` .deb |
| Google Meet | 🟣 browser | No client needed |

## Productivity / office

| Windows | Linux | Method |
|---|---|---|
| Microsoft Office desktop | 🟣 Office Web in browser, or 🟡 LibreOffice / OnlyOffice (offline) | `apt install libreoffice` or `flatpak install onlyoffice.desktopeditors` |
| Microsoft Outlook | 🟣 Outlook Web, or 🟡 Thunderbird (with the Owl/ExQuilla add-on for Exchange) | `apt install thunderbird` |
| OneNote | 🟡 **Obsidian** / **Logseq** / **Joplin** | `flatpak install md.obsidian.Obsidian` |
| Notion | 🟣 web app | Or use the `notion-app-enhanced` Electron wrapper |
| Microsoft Visio | 🟡 **draw.io** (desktop) / **diagrams.net** | `flatpak install com.jgraph.drawio.desktop` |
| Microsoft Project | 🟡 **ProjectLibre** | `apt install projectlibre` (older) or download newer .deb |
| Adobe Acrobat / Nitro Pro / Foxit | 🟡 **Okular** / **Evince** for view; **Master PDF Editor** or **PDF Studio** for full edit | `apt install okular` (view); pay for Master PDF if you need edit |

## Image / video / creative

| Windows | Linux | Method |
|---|---|---|
| Adobe Photoshop | 🟡 **GIMP** or **Krita** (free); ⚠️ Photoshop itself doesn't run native | `apt install gimp krita`. For real Photoshop → Win11 VM |
| Adobe Illustrator | 🟡 **Inkscape** | `apt install inkscape` |
| Adobe Premiere Pro | ✅ **DaVinci Resolve** (free version is excellent on Linux) | Download from `blackmagicdesign.com` |
| Adobe After Effects | 🟡 **Natron** (compositing only, no exact equivalent) | `apt install natron` |
| Adobe Lightroom | 🟡 **Darktable** or **RawTherapee** | `apt install darktable` |
| Adobe Audition | 🟡 **Audacity** or **Reaper** (paid) | `apt install audacity` |
| Cinema 4D / Maya / 3ds Max | 🟡 **Blender** (free, excellent) | `apt install blender` |
| OBS Studio | ✅ OBS Studio | `apt install obs-studio` |
| Figma | 🟣 web | First-class browser app |

## File management / archiving

| Windows | Linux | Method |
|---|---|---|
| 7-Zip | ✅ `p7zip` (CLI) / **File Roller** / **Engrampa** (GUI) | `apt install p7zip-full file-roller` |
| WinRAR | 🟡 `unrar` (CLI) / above GUIs | `apt install unrar` |
| Total Commander | 🟡 **Krusader** or **Double Commander** | `apt install doublecmd-gtk` |
| Everything (search) | 🟡 `fd` + `rg` (CLI) / **FSearch** (GUI) | `apt install fd-find ripgrep fsearch` |
| WizTree (disk analysis) | 🟡 **Baobab** / **ncdu** (CLI) | `apt install baobab ncdu` |
| Google Drive (sync) | 🟡 **rclone** (CLI) / **InSync** (paid GUI) | `apt install rclone` |
| Dropbox | ✅ Dropbox | Dropbox's official .deb |
| OneDrive | 🟡 **abraunegg/onedrive** (CLI) — no first-party Linux | `apt install onedrive` (from PPA) |

## Terminal / SSH / dev

| Windows | Linux | Method |
|---|---|---|
| Windows Terminal | ✅ **Foot** (Wayland, set up in §3) / **Alacritty** / **WezTerm** / **Kitty** | `apt install alacritty` etc. |
| PuTTY | 🟡 native `ssh` | Built-in. For GUI key management: `apt install seahorse` |
| WinSCP / FileZilla | ✅ **FileZilla** | `apt install filezilla` |
| MobaXterm | 🟡 native shell + tmux + sshfs | `apt install tmux sshfs` |
| Git (Git for Windows / Git Bash) | ✅ native git | `apt install git` |
| GitHub Desktop | 🟡 **Gitg** / **Sublime Merge** / **GitKraken** (paid) | `apt install gitg` |
| GitKraken | ✅ GitKraken | GitKraken's .deb |
| GitHub CLI (`gh`) | ✅ `gh` | GitHub's official apt repo |
| Docker Desktop | ✅ Docker Engine (no Desktop needed) | See `SETUP.md` §4.4 — runs lighter on Linux |
| Postman / Insomnia | ✅ Both native | `snap install postman` or `flatpak install rest.insomnia.Insomnia` |
| HTTPie | ✅ HTTPie | `apt install httpie` |
| WSL | ⚠️ N/A — you ARE Linux now | (moot) |

## Database / data

| Windows | Linux | Method |
|---|---|---|
| SQL Server Management Studio | 🟡 **Azure Data Studio** (cross-platform) | MS .deb |
| DBeaver | ✅ DBeaver | `apt install dbeaver-ce` |
| TablePlus | ✅ TablePlus | `tableplus.com` .deb |
| Beekeeper Studio | ✅ Beekeeper | .deb |
| MongoDB Compass | ✅ Compass | MongoDB's .deb |
| pgAdmin | ✅ pgAdmin | pgAdmin's apt repo |

## Cloud / DevOps / SRE (already covered in SETUP.md §4)

| Windows | Linux | Method |
|---|---|---|
| AWS CLI | ✅ awscli v2 | `SETUP.md` §4.1 |
| kubectl / helm / k9s / kind | ✅ all native | `SETUP.md` §4.2 |
| Terraform / OpenTofu | ✅ both native | `SETUP.md` §4.3 |
| Lens (K8s GUI) | ✅ Lens | `flatpak install dev.k8slens.OpenLens` |
| Cisco AnyConnect VPN | 🟡 **OpenConnect** (CLI / NetworkManager plugin) | `apt install network-manager-openconnect-gnome` |
| Palo Alto GlobalProtect | ✅ GlobalProtect for Linux | Download from your PAN portal |
| WireGuard | ✅ wireguard | `apt install wireguard` |

## Password / security

| Windows | Linux | Method |
|---|---|---|
| 1Password | ✅ 1Password | 1Password's apt repo |
| Bitwarden | ✅ Bitwarden | `snap install bitwarden` or .deb |
| KeePass | ✅ **KeePassXC** | `apt install keepassxc` |
| LastPass | 🟣 browser extension | Web vault + extension |
| Authy | 🟡 **2FAS** (mobile-first), **Bitwarden Send** for OTP backup, or 🟣 web | Note: Authy desktop deprecated everywhere |

## Hardware vendor software

| Windows | Linux | Method |
|---|---|---|
| Logitech G Hub / Options+ | 🟡 **Solaar** | `apt install solaar` — Logitech Unifying / Bolt devices |
| Razer Synapse | 🟡 **OpenRazer** + **Polychromatic** | `apt install` from OpenRazer PPA |
| Corsair iCue | 🟡 **OpenRGB** / **ckb-next** | `flatpak install org.openrgb.OpenRGB` |
| Elgato Stream Deck | 🟡 **streamdeck-ui** | `pipx install streamdeck-ui` |
| NVIDIA Control Panel | 🟡 `nvidia-settings` + `nvidia-smi` | Comes with the driver package |
| ASUS Armory Crate / MSI Center | 🟡 mostly hardware-vendor-specific — usually unsupported | Check Arch wiki for your specific board |

## Remote desktop / screen sharing

| Windows | Linux | Method |
|---|---|---|
| Windows RDP client | ✅ **Remmina** (multi-protocol) | `apt install remmina remmina-plugin-rdp` |
| AnyDesk | ✅ AnyDesk | AnyDesk's .deb |
| TeamViewer | ✅ TeamViewer | TeamViewer's .deb |
| Parsec | ✅ Parsec | parsec.app .deb |
| Moonlight (Steam streaming) | ✅ Moonlight | `flatpak install com.moonlight_stream.Moonlight` |

## Media

| Windows | Linux | Method |
|---|---|---|
| VLC | ✅ VLC | `apt install vlc` |
| MPC-HC | 🟡 **mpv** (CLI/lightweight) / **Celluloid** (GUI for mpv) | `apt install mpv celluloid` |
| Spotify | ✅ Spotify | `snap install spotify` or flatpak |
| iTunes / Apple Music | 🟣 music.apple.com (web) | No native client |
| Plex | ✅ Plex Media Server + Plex Desktop | plex.tv .deb |
| Jellyfin | ✅ native | `apt install jellyfin` |

## Torrent / P2P

| Windows | Linux | Method |
|---|---|---|
| qBittorrent | ✅ qBittorrent | `apt install qbittorrent` |
| Transmission | ✅ Transmission | `apt install transmission-gtk` |

## Diagramming / whiteboard

| Windows | Linux | Method |
|---|---|---|
| draw.io / diagrams.net | ✅ drawio-desktop | `flatpak install com.jgraph.drawio.desktop` |
| Lucidchart | 🟣 web | First-class |
| Excalidraw | 🟣 web / 🟡 Excalidraw Desktop | `flatpak install com.github.excalidraw.ExcalidrawDesktop` |
| Miro | 🟣 web | First-class |

## Mobile dev

| Windows | Linux | Method |
|---|---|---|
| Android Studio | ✅ Android Studio | `snap install android-studio --classic` |
| scrcpy | ✅ scrcpy | `apt install scrcpy` |
| ADB | ✅ adb | `apt install android-tools-adb` |
| Xcode / iOS Simulator | 🔴 — | macOS only. Mac mini or CI macOS runners |

## Gaming (you said this is past you, but for completeness)

| Windows | Linux | Method |
|---|---|---|
| Steam | ✅ Steam | `apt install steam` — Proton runs ~80% of Win games (check `protondb.com`) |
| Epic Games Launcher | 🟡 **Heroic Games Launcher** (Linux client for Epic + GOG) | `flatpak install com.heroicgameslauncher.hgl` |
| GOG Galaxy | 🟡 same as above (Heroic) | |
| Discord (gaming use) | ✅ Discord | (above) |
| Roblox | 🔴 — | No Linux client; anti-cheat blocks Proton |
| 🎮 Games with kernel anti-cheat (Valorant, modern CoD, Destiny 2, Fortnite) | 🔴 — | Win11 VM with GPU passthrough is possible but heavy lift |
| 🎮 Stardew Valley / Terraria / Hollow Knight / most indies | ✅ native Linux builds on Steam | Just install via Steam |

## Categories where there's typically *no* Linux equivalent

- **iOS development** — Mac required (Mac mini or CI runner)
- **Adobe Creative Suite (real ones, not GIMP)** — Win11 VM
- **Microsoft Office macros (heavy VBA)** — Win11 VM if you need them to *just work*
- **Some banking/government auth tools** (rare) — Win11 VM
- **Some kernel-anti-cheat games** — Win11 VM with GPU passthrough is theoretically possible but a lot of work

## When in doubt

- [`alternativeto.net`](https://alternativeto.net) — crowdsourced search, filter by "Linux"
- `apt search <keyword>` — searches the local repo
- [`flathub.org`](https://flathub.org) — sandboxed cross-distro apps
- [`pkgs.org`](https://pkgs.org) — package search across all distros
