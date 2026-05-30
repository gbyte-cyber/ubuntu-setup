# CachyOS workstation setup — for an SRE who builds with Claude

A two-phase setup. **Phase A** is a short list of commands you type by hand to get
from a blank disk to a working KDE desktop with Claude Code logged in. **Phase B**
is everything else — you paste one prompt and Claude Code does it while you watch.

> **Why CachyOS?**
> Arch-based rolling release with an optimized kernel (EEVDF scheduler, PGO+LTO compiled;
> BORE available as an opt-in variant). NVIDIA drivers, SRE tooling, and KVM all install
> from official repos or AUR — no PPAs, no curl-pipe-bash scripts, no broken repo URLs.
> Btrfs + snapper + snap-pac ship pre-configured and work correctly because CachyOS uses
> systemd-boot (no GRUB/argon2id LUKS2 incompatibility). paru (AUR helper) pre-installed.
> Plasma 6, always current.

---

## Phase A — by hand (blank disk → working desktop + Claude Code)

### A1. Make the install USB (on any working machine)

1. Download the **CachyOS KDE** ISO from `cachyos.org/download`.
2. Write it with **Rufus** (`rufus.ie`) in DD mode, or **balenaEtcher** — accept defaults.

### A2. BIOS/UEFI (one reboot into firmware: Del / F2)

Enable: **Virtualization (VT-x/AMD-V)**, **TPM 2.0**, **IOMMU (VT-d/AMD-Vi)**.
Leave **Secure Boot ON** (CachyOS ships signed bootloader). Set **CSM/Legacy = off**.
Save and boot the USB.

### A3. Install CachyOS (Calamares graphical installer)

Boot USB → **Install CachyOS**. Click through:

1. Language, keyboard, timezone.
2. **Partitioning:** "Erase disk". Tick **"Encrypt system (LUKS2)"** — set a passphrase.
   Tick **"Use Btrfs"** — the installer creates `@`, `@home`, `@log`, `@cache`,
   `@snapshots` subvolumes automatically, and configures systemd-boot correctly.
3. Set hostname + user (`jgonzalez`) + password.
4. Install → **Restart** → remove USB.

You boot to the SDDM login screen (LUKS passphrase first), then KDE Plasma 6.

### A4. First commands (open **Konsole** from the app menu)

```bash
# Full system update first (paru handles both pacman + AUR, pre-installed on CachyOS):
paru -Syu

# Essential tools + Node for Claude Code:
sudo pacman -S --needed git base-devel curl wget unzip jq nodejs npm

# Claude Code:
sudo npm install -g @anthropic-ai/claude-code
```

### A5. Log in to Claude Code

```bash
claude
```

It prints a login URL. Firefox is already on the system — paste the URL, authorize, done.

### A6. NVIDIA driver (RTX 20xx and newer — one command)

```bash
sudo pacman -S nvidia nvidia-utils nvidia-settings
# Reboot so the driver activates and nouveau is blacklisted automatically:
sudo reboot
```

After reboot verify: `nvidia-smi` should show your GPU and driver version.

### A7. Snapper (Btrfs snapshots — tune the pre-installed config)

CachyOS ships snapper, snap-pac, and btrfs-progs pre-installed and pre-configured.
You only need to adjust the retention policy and verify the timers are running:

```bash
# Tune retention (default keeps too many):
sudo sed -i 's/^TIMELINE_LIMIT_HOURLY=.*/TIMELINE_LIMIT_HOURLY="5"/;
             s/^TIMELINE_LIMIT_DAILY=.*/TIMELINE_LIMIT_DAILY="7"/;
             s/^TIMELINE_LIMIT_WEEKLY=.*/TIMELINE_LIMIT_WEEKLY="2"/;
             s/^TIMELINE_LIMIT_MONTHLY=.*/TIMELINE_LIMIT_MONTHLY="1"/;
             s/^TIMELINE_LIMIT_YEARLY=.*/TIMELINE_LIMIT_YEARLY="0"/' \
             /etc/snapper/configs/root

sudo systemctl enable --now snapper-timeline.timer snapper-cleanup.timer snapper-boot.timer
snapper list   # should show existing boot snapshots
```

snap-pac automatically creates pre/post snapshots on every `paru`/`pacman` transaction.
To roll back: reboot → at the systemd-boot menu, pick a snapshot → boot,
then `sudo snapper rollback`.

### A8. Get the playbook and hand off

```bash
git clone https://github.com/gbyte-cyber/ubuntu-setup ~/setup
cd ~/setup
claude
```

Then paste the **Phase B bootstrap prompt** below. That's the end of hand-typing.

---

## Phase B — paste this into Claude Code

```
You are configuring a fresh CachyOS (KDE Plasma 6, Arch-based) workstation for an
SRE/DevOps engineer who builds products with Claude's help. The OS is installed,
booting, NVIDIA driver active, Btrfs+snapper snapshots enabled. This repo (~/setup)
has the task reference below.

HARD GUARDRAILS — do not cross these without asking me first:
- NEVER modify the EFI partition, systemd-boot config, or run bootctl / efibootmgr.
  The installer configured boot correctly. Leave it alone.
- NEVER change SDDM or the display-manager config in a way that could prevent login.
- NEVER reformat, repartition, or run cryptsetup/mkfs on any disk.
- NEVER run rm -rf on a path outside the project workspace.
- Prefer pacman for official packages, paru for AUR. Only fall back to curl-pipe-bash
  or manual builds if the package genuinely does not exist in either. Never add
  third-party repos without asking.
- Install one logical group at a time, verify it works, then move on.

Do these in order, verifying each before the next:
1. SRE toolchain: AWS CLI v2, kubectl, helm, k9s, kind, OpenTofu, Docker, uv, fnm,
   VS Code. (Reference commands in SETUP.md "Toolchain reference".)
2. KVM + virt-manager + swtpm, ready for a Windows 11 VM (don't create the VM yet —
   tell me when the stack is ready and I'll supply the ISO).
3. Restore pair-coder project state: run ~/setup/restore.sh once I confirm the
   backup drive is mounted (the *.zip bundles are not in this repo — I'll provide them).
4. Install the least-privilege Claude Code settings.json from
   .claude-settings-starter.json (only if I don't already have one).

OPTIONAL, only if I ask: Sway as a second session alongside KDE, offsite backups.
Don't start these unprompted.

Confirm you understand the guardrails, then begin with step 1.
```

---

## Toolchain reference (Claude executes these in Phase B)

> pacman/paru replaces every PPA, curl-pipe-bash install, and broken repo URL
> from the Kubuntu playbook. All packages are either in the official Arch repos
> or AUR.

### AWS CLI v2

```bash
paru -S aws-cli-v2
aws --version
```

### kubectl, helm, k9s, kind

```bash
sudo pacman -S kubectl helm k9s
paru -S kind-bin
kubectl version --client && helm version --short && k9s version --short && kind version
```

### OpenTofu

```bash
paru -S opentofu
tofu --version
```

### Docker

```bash
sudo pacman -S docker docker-compose docker-buildx
sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"
# Log out/in for group to apply, then:
docker run --rm hello-world
```

### uv (Python) + fnm (Node version manager)

```bash
# uv is in cachyos-extra repo:
sudo pacman -S uv
# fnm is in AUR:
paru -S fnm
echo 'eval "$(fnm env --use-on-cd)"' >> ~/.bashrc
source ~/.bashrc
fnm install --lts && fnm default lts-latest
node --version   # should show LTS version via fnm
uv --version
```

### VS Code

```bash
paru -S visual-studio-code-bin
code --version
```

### KVM + virt-manager + swtpm

```bash
sudo pacman -S qemu-full libvirt virt-manager bridge-utils swtpm edk2-ovmf
sudo usermod -aG libvirt,kvm "$USER"
sudo systemctl enable --now libvirtd
virt-host-validate    # expect PASS for kvm/libvirt/IOMMU
```

Windows 11 VM settings (in virt-manager): UEFI firmware `OVMF_CODE_4M.secboot.fd`,
add TPM (Emulated, TIS, v2.0), 4+ vCPU host-passthrough, 8 GB RAM, 80 GB qcow2, NAT.
Activate with the key/MSA from the old Windows install, then snapshot `clean-activated`.

---

## Personal apps (Phase B step 5)

```bash
# Browsers + mail
sudo pacman -S firefox thunderbird

# Communication
sudo pacman -S discord

# Office + media
sudo pacman -S libreoffice-fresh vlc

# Optional extras — add as needed:
# paru -S spotify          # music
# sudo pacman -S gimp      # image editing
# sudo pacman -S obs-studio # screen recording
# paru -S bottles          # Windows apps via Wine
```

> On CachyOS, none of these need snaps or PPAs. All come from official Arch repos
> or AUR and update with the rest of the system via `paru -Syu`.

---

## Optional: Sway as a second session

KDE stays your default. To also have Sway at the login screen:

```bash
sudo pacman -S sway swaybg swayidle swaylock waybar foot wofi \
  xorg-xwayland grim slurp wl-clipboard dunst
mkdir -p ~/.config/sway && cp /etc/sway/config ~/.config/sway/config
```

Log out → at SDDM pick the session (gear icon) → **Sway**. No greetd needed —
SDDM lists every installed session automatically.

---

## Restore pair-coder (Phase B step 3)

```bash
cd ~/setup
./restore.sh    # default target ~/projects/pair-coder
```

The zip bundles (`project-state.zip`, `claude-state.zip`) must be in `~/setup/`
first — copy from your backup drive. The script is idempotent; re-run at any time.

---

## Security

- **Disk:** LUKS2 via Calamares (Phase A3) — full-disk encryption at rest.
- **Snapshots:** snapper + snap-pac — every pacman transaction is reversible.
- **Firewall:** `sudo pacman -S ufw && sudo ufw enable` (denies all inbound).
- **Claude Code:** `restore.sh` installs a least-privilege `~/.claude/settings.json`.
  After a week of real use run `/fewer-permission-prompts` to tune the allowlist.
  Never use `--dangerously-skip-permissions`.

---

## Appendix: Windows 11 license preservation

```powershell
# On the old Windows machine before wiping:
(Get-CimInstance -ClassName SoftwareLicensingService).OA3xOriginalProductKey
slmgr.vbs /dli   # RETAIL/VOLUME = transferable; OEM = hardware-tied
```

Reuse this key (or MSA digital entitlement) when activating the Windows 11 VM.

---

## Appendix: Key differences from the Kubuntu playbook

| Topic | Kubuntu 24.04 | CachyOS |
|---|---|---|
| Package manager | apt + 4 PPAs + curl scripts | pacman + paru pre-installed |
| NVIDIA | `ubuntu-drivers` + reboot dance | `pacman -S nvidia` + reboot |
| Kernel | Generic HWE | EEVDF optimized, PGO+LTO (BORE opt-in via linux-cachyos-bore) |
| Btrfs snapshots | Optional, complex GRUB config | Pre-configured, systemd-boot, snap-pac |
| paru / AUR helper | Not available | Pre-installed |
| Plasma version | 5.x | 6.x |
| Release model | Fixed LTS (2-year cycle) | Rolling |
| Helm repo | baltocdn (broken in 2026) | `pacman -S helm` |
| OpenTofu | Install script | `paru -S opentofu` |
| VS Code | Microsoft apt repo | `paru -S visual-studio-code-bin` |
