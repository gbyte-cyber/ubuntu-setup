# pair-coder host setup — Ubuntu 24.04 + Sway + Btrfs/LUKS + Docker + KVM/Win11

## Bootstrap prompt (paste this into Claude Code on first run)

```
You are finishing the setup of a fresh Ubuntu 24.04 install on a desktop workstation.
The full playbook is SETUP.md in this repo (~/ubuntu-setup/SETUP.md).

Current state:
- §0–§1 complete: LUKS2 + Btrfs + subvolumes installed and booting.
- GRUB modules live on the EFI partition (--boot-directory=/boot/efi) due to argon2id/GRUB incompatibility.
  When running grub-mkconfig always write to: grub-mkconfig -o /boot/efi/grub/grub.cfg
- §2 partially done: apt updated, snapper and inotify-tools installed.
  grub-btrfs was not available via apt — install from source: https://github.com/Antynea/grub-btrfs
  After installing grub-btrfs set GRUB_BTRFS_GRUB_DIRNAME="/boot/efi/grub" in /etc/default/grub-btrfs/config
- §3 (Sway) not started — currently on console, do §3 last.
- §4 (SRE toolchain) not started.
- §5 (KVM + Win11 VM) not started.

Tasks in order:
1. Finish §2: grub-btrfs from source, snapper configs, retention policy, enable timers.
2. §4: full SRE toolchain (AWS CLI, kubectl, helm, k9s, kind, OpenTofu, Docker, uv, fnm, VS Code).
3. §5: KVM stack + Win11 VM.
4. §6: run restore.sh for pair-coder project state.
5. §3: Sway + greetd (do this last so GUI doesn't interfere with console work).

Fix any missing packages or changed repo URLs as you go — do not stop and ask, just adapt.
Use apt, curl, or build from source as needed. Prefer official upstream sources over PPAs.
```

---

End-to-end playbook for converting the desktop from Windows 11 Pro to a focused dev workstation.

**Locked decisions** (from QA):
- Distro: **Ubuntu 24.04 LTS minimal** + **Sway** tiling WM (Wayland)
- Disk: **LUKS** full-disk encryption + **Btrfs** with subvolumes + **snapper** snapshots
- Containers: **Docker** (official repo, not `docker.io`)
- Virtualization: **KVM + virt-manager + swtpm**, with a **Windows 11 Pro VM** built and snapshotted as a baseline

iOS is out of scope; if it ever enters your roadmap, plan a Mac mini or CI macOS runners on the side — Ubuntu doesn't change.

---

## §0  Before you wipe anything (do this on Windows, today)

### §0.1  Preserve the Windows 11 Pro license

```powershell
# Link to your Microsoft account first:
#   Settings → Accounts → Your info → Sign in with a Microsoft account instead.

# Extract product key — save outside the machine:
(Get-CimInstance -ClassName SoftwareLicensingService).OA3xOriginalProductKey

# Note license type — decides VM strategy:
slmgr.vbs /dli
# RETAIL  -> fully transferable to the VM
# OEM     -> tied to hardware per EULA; gray area to move to VM
# VOLUME  -> transfers fine
```

### §0.2  Three safety nets

1. **Suspend BitLocker** (if on) before imaging:
   *Settings → Privacy & security → Device encryption → Off*, or `manage-bde -off C:` from admin PowerShell.
2. **Full disk image** to an external drive with **Macrium Reflect Free** or **Clonezilla**. Keep for 2–4 weeks post-migration.
3. **Windows 11 install USB** via Microsoft Media Creation Tool — always-available recovery.

### §0.3  Move the bundle off the laptop and onto the desktop

The `pair-coder-migration\` folder lives on the *source laptop*. Copy it to a USB stick (the same one you'll later use for the Ubuntu installer is fine), then **plug it into the desktop and copy the folder onto `C:\` somewhere** — you'll run `inventory.ps1` on the desktop's Windows in the next step, before wiping.

### §0.4  Inventory the desktop's current apps

While Windows is still booted on the desktop, capture what's actually installed so we can map it to Linux equivalents during §4. From an admin PowerShell on the **desktop**:

```powershell
cd C:\path\to\pair-coder-migration
.\inventory.ps1
# Writes:
#   windows-inventory.json   (machine-readable)
#   windows-inventory.md     (human-readable table with empty "Linux equivalent" column)
```

It reads the three Uninstall registry hives + scans Desktop/Downloads/Documents/Tools for portable `.exe` files, filtering out driver/runtime noise. Takes ~5 seconds.

**Then for each app, fill the "Linux equivalent" column** using one of these sources (in order of effort):
- `windows-inventory.md` already groups apps; you'll recognize most categories
- [`alternativeto.net`](https://alternativeto.net) — crowdsourced Win→Linux mapping per app
- This bundle's `linux-equivalents.md` (next section) — pre-baked mapping for common SRE/DevOps + creative tooling
- "Win11 VM only" — for Adobe Suite, native Office, anything with no Linux story

Save the filled-in markdown back onto the USB before wiping — you'll consult it during §4 toolchain install. Or, if you'd rather have me do the mapping, share `windows-inventory.md` with Claude Code (back on the laptop, or via cloud) and ask for matched `apt install` / `flatpak install` lines.

> **Alternative tools** if you'd rather not run this script: `winget export -o desktop-winget.json --include-versions` (built-in, only catches winget-managed apps); **Belarc Advisor** (free, full HTML inventory, no Linux mapping). Our `inventory.ps1` is the smallest thing that catches all three sources (registry + non-winget installers + portable .exe).

### §0.5  BIOS/UEFI prep (reboot into firmware, F2/Del/F12 depending on board)

Enable:
- **Virtualization** (VT-x / AMD-V) — required for KVM
- **IOMMU** (VT-d / AMD-Vi) — useful for future GPU passthrough into VMs
- **TPM 2.0** — needed for the Win11 VM (passes through to swtpm; helps with disk encryption hardware-binding if you want it)
- **Secure Boot** — leave on; Ubuntu 24.04 ships signed shim/grub
- **CSM/Legacy boot** — off; pure UEFI

### §0.6  Make the Ubuntu install USB

Download **Ubuntu Server 24.04 LTS** ISO (`ubuntu-24.04.x-live-server-amd64.iso`) from `ubuntu.com/download/server`. Server image gives us the minimal base we want; we'll add Sway by hand.

On the Windows laptop, write it with **Rufus** (`rufus.ie`) — pick "DD image" mode, not "ISO image" mode, to avoid Rufus's hybrid hacks.

### §0.7  LiveUSB hardware rehearsal (do **not** install yet)

Boot the desktop from the USB → choose "Try or Install Ubuntu" → at the installer welcome, hit Ctrl-Alt-F2 to drop to a shell, or pick "Help → Enter Shell". Verify:

- `ip a` — Ethernet detected? WiFi if no Ethernet: `nmcli device wifi list`
- `lspci -k | grep -A 2 VGA` — GPU recognized, driver attached?
- `lsusb` — webcam, bluetooth controller, etc. listed?
- `aplay -l` — audio device?
- Connect a second monitor — does `xrandr` or `swaymsg` list both outputs? (Wayland is fine here.)

If anything critical is missing (WiFi chipset, GPU class), don't proceed — research the chipset first.

---

## §1  Install Ubuntu — manual LUKS + Btrfs + subvolumes

The Ubuntu Server installer doesn't offer Btrfs with subvolumes directly. We'll do it the right way: partition + LUKS + Btrfs from a shell, then `debootstrap` the base system. This is the "Arch install" pattern applied to Ubuntu — your prior Arch experience maps directly.

### §1.1  Drop to a root shell from the LiveUSB

At the installer welcome → "Help" → "Enter Shell". Or Ctrl-Alt-F2. Then:

```bash
sudo -i
# Verify you're on the live system, not an installed disk:
df -h /
```

### §1.2  Find your target disk

```bash
lsblk -d -o NAME,SIZE,MODEL
# Expect something like nvme0n1 or sda. Set:
DISK=/dev/nvme0n1    # <-- substitute your actual disk
```

> ⚠️ Everything below wipes `$DISK`. Triple-check `lsblk` output before continuing.

### §1.3  Partition (GPT, ESP + LUKS)

```bash
sgdisk --zap-all "$DISK"
sgdisk -n1:0:+1G    -t1:ef00 -c1:ESP    "$DISK"
sgdisk -n2:0:0      -t2:8309 -c2:cryptroot "$DISK"
partprobe "$DISK"
lsblk "$DISK"
```

For NVMe partitions are `${DISK}p1`, `${DISK}p2`. For SATA they're `${DISK}1`, `${DISK}2`. Set:

```bash
ESP="${DISK}p1"   # or ${DISK}1 for SATA
CRYPT="${DISK}p2" # or ${DISK}2
```

### §1.4  LUKS2 + open

```bash
cryptsetup luksFormat --type luks2 --hash sha512 --pbkdf argon2id --iter-time 5000 "$CRYPT"
# Type YES, then enter a strong passphrase. Use your password manager.
cryptsetup open "$CRYPT" cryptroot
```

### §1.5  Btrfs + subvolumes

```bash
mkfs.vfat -F32 -n ESP "$ESP"
mkfs.btrfs -L ubuntu /dev/mapper/cryptroot

mount /dev/mapper/cryptroot /mnt
btrfs subvolume create /mnt/@
btrfs subvolume create /mnt/@home
btrfs subvolume create /mnt/@var_log     # excluded from snapshots
btrfs subvolume create /mnt/@var_cache   # excluded from snapshots
btrfs subvolume create /mnt/@snapshots   # snapper's home
umount /mnt

MOUNTOPTS="noatime,compress=zstd:3,space_cache=v2,ssd,discard=async"
mount -o "${MOUNTOPTS},subvol=@"           /dev/mapper/cryptroot /mnt
mkdir -p /mnt/{home,var/log,var/cache,.snapshots,boot/efi}
mount -o "${MOUNTOPTS},subvol=@home"       /dev/mapper/cryptroot /mnt/home
mount -o "${MOUNTOPTS},subvol=@var_log"    /dev/mapper/cryptroot /mnt/var/log
mount -o "${MOUNTOPTS},subvol=@var_cache"  /dev/mapper/cryptroot /mnt/var/cache
mount -o "${MOUNTOPTS},subvol=@snapshots"  /dev/mapper/cryptroot /mnt/.snapshots
mount "$ESP" /mnt/boot/efi
```

### §1.6  Bootstrap Ubuntu 24.04 noble

```bash
apt update && apt install -y debootstrap arch-install-scripts
debootstrap --arch=amd64 noble /mnt http://archive.ubuntu.com/ubuntu/

# Generate fstab from current mounts (genfstab is from arch-install-scripts):
genfstab -U /mnt >> /mnt/etc/fstab
cat /mnt/etc/fstab   # sanity-check
```

### §1.7  Chroot, install kernel + initramfs + GRUB

```bash
for d in dev proc sys run; do mount --rbind /$d /mnt/$d; mount --make-rslave /mnt/$d; done
chroot /mnt /usr/bin/env bash
# === inside chroot ===

export DEBIAN_FRONTEND=noninteractive
echo "ubuntu-desktop" > /etc/hostname           # name your host whatever you like
sed -i 's|main$|main universe restricted multiverse|' /etc/apt/sources.list
apt update
apt install -y \
  linux-image-generic linux-headers-generic \
  systemd-sysv cryptsetup cryptsetup-initramfs btrfs-progs \
  grub-efi-amd64 grub-efi-amd64-signed shim-signed \
  network-manager openssh-client sudo locales tzdata \
  vim curl ca-certificates gnupg lsb-release zstd

# Locale, timezone:
locale-gen en_US.UTF-8
echo "LANG=en_US.UTF-8" > /etc/default/locale
ln -sf /usr/share/zoneinfo/America/Mexico_City /etc/localtime  # adjust
hwclock --systohc 2>/dev/null || true

# crypttab so the initramfs unlocks at boot:
CRYPT_UUID=$(blkid -s UUID -o value /dev/disk/by-uuid/$(ls /dev/disk/by-uuid/ | head -1) || true)
# Better: derive from CRYPT directly
CRYPT_UUID=$(blkid -s UUID -o value "$(findmnt -no SOURCE / | xargs -I{} cryptsetup status {} 2>/dev/null | awk '/device/ {print $2}')")
echo "cryptroot UUID=${CRYPT_UUID} none luks,discard" > /etc/crypttab
update-initramfs -u -k all

# GRUB:
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Ubuntu --recheck
sed -i 's|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"|' /etc/default/grub
update-grub

# Root password (you'll lock root after creating your user):
passwd
```

### §1.8  Create your user, sudoers

```bash
USERNAME=jgonzalez   # adjust
adduser --gecos "" "$USERNAME"
usermod -aG sudo,plugdev,audio,video,render "$USERNAME"

# Require password for sudo, no caching across sessions:
cat > /etc/sudoers.d/10-pair-coder <<'EOF'
Defaults timestamp_timeout=0
Defaults !tty_tickets
EOF
chmod 440 /etc/sudoers.d/10-pair-coder

# Lock the root account (your user has sudo):
passwd -l root

# Enable services:
systemctl enable NetworkManager ssh
```

### §1.9  Exit, unmount, reboot

```bash
exit                          # leave chroot
umount -R /mnt
cryptsetup close cryptroot
reboot
```

Pull the USB during POST. At GRUB, boot the new install. Enter LUKS passphrase. Log in as your user.

---

## §2  First boot — networking and snapshots

```bash
# Network (if not wired):
sudo nmtui            # or: nmcli device wifi connect '<SSID>' password '<pwd>'

# System update:
sudo apt update && sudo apt full-upgrade -y

# Snapper + grub-btrfs for "boot into snapshot" capability:
sudo apt install -y snapper grub-btrfs inotify-tools

# Snapper config for / and /home:
sudo umount /.snapshots
sudo rm -rf /.snapshots
sudo snapper -c root create-config /
sudo snapper -c home create-config /home
# Snapper expects /.snapshots to be its own subvolume — it just made one.
# We had a separate @snapshots; either delete the new ones and remount @snapshots,
# or accept snapper's per-config layout. The simpler path:
sudo btrfs subvolume delete /.snapshots
sudo mkdir /.snapshots
sudo mount -a            # re-mounts @snapshots

# Retention policy (edit per taste):
sudo sed -i 's/^TIMELINE_LIMIT_HOURLY=.*/TIMELINE_LIMIT_HOURLY="5"/;
             s/^TIMELINE_LIMIT_DAILY=.*/TIMELINE_LIMIT_DAILY="7"/;
             s/^TIMELINE_LIMIT_WEEKLY=.*/TIMELINE_LIMIT_WEEKLY="2"/;
             s/^TIMELINE_LIMIT_MONTHLY=.*/TIMELINE_LIMIT_MONTHLY="1"/;
             s/^TIMELINE_LIMIT_YEARLY=.*/TIMELINE_LIMIT_YEARLY="0"/' \
             /etc/snapper/configs/root

sudo systemctl enable --now snapper-timeline.timer snapper-cleanup.timer
sudo systemctl enable --now grub-btrfsd
```

Now every `apt` install creates pre/post snapshots, and `snapper list` shows them. To boot into a snapshot if something breaks: at GRUB, pick "Ubuntu snapshots" → choose timestamp.

---

## §3  Sway tiling WM (Wayland)

```bash
sudo apt install -y \
  sway swaybg swayidle swaylock waybar foot wofi mako \
  xwayland grim slurp wl-clipboard kanshi brightnessctl playerctl \
  pipewire pipewire-pulse wireplumber pavucontrol \
  fonts-noto fonts-firacode \
  greetd

# Tuigreet greeter (minimal TUI login):
sudo apt install -y greetd
sudo tee /etc/greetd/config.toml > /dev/null <<'EOF'
[terminal]
vt = 1
[default_session]
command = "tuigreet --time --remember --cmd sway"
user = "greeter"
EOF
sudo apt install -y greetd-tuigreet || true   # if pkg missing, build/install separately
sudo systemctl enable greetd
```

Starter Sway config — drop into `~/.config/sway/config`:

```bash
mkdir -p ~/.config/sway
cp /etc/sway/config ~/.config/sway/config
# Edit ~/.config/sway/config: bind your terminal to foot, set wallpaper, configure outputs with kanshi.
```

Reboot. Tuigreet appears → log in → Sway starts. `Mod+Enter` opens a terminal (foot).

---

## §4  SRE/DevOps toolchain

### §4.1  AWS CLI v2

```bash
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
cd /tmp && unzip -q awscliv2.zip && sudo ./aws/install
aws --version
```

### §4.2  kubectl, helm, k9s, kind

```bash
# kubectl (official Kubernetes apt repo):
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.31/deb/Release.key \
  | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.31/deb/ /' \
  | sudo tee /etc/apt/sources.list.d/kubernetes.list
sudo apt update && sudo apt install -y kubectl

# helm:
curl https://baltocdn.com/helm/signing.asc | sudo gpg --dearmor -o /etc/apt/keyrings/helm.gpg
echo "deb [signed-by=/etc/apt/keyrings/helm.gpg] https://baltocdn.com/helm/stable/debian/ all main" \
  | sudo tee /etc/apt/sources.list.d/helm.list
sudo apt update && sudo apt install -y helm

# k9s (GitHub release):
K9S_VER=$(curl -fsSL https://api.github.com/repos/derailed/k9s/releases/latest | jq -r .tag_name)
curl -fsSL "https://github.com/derailed/k9s/releases/download/${K9S_VER}/k9s_Linux_amd64.tar.gz" \
  | sudo tar -xz -C /usr/local/bin k9s

# kind (local K8s):
KIND_VER=$(curl -fsSL https://api.github.com/repos/kubernetes-sigs/kind/releases/latest | jq -r .tag_name)
sudo curl -fsSL -o /usr/local/bin/kind \
  "https://kind.sigs.k8s.io/dl/${KIND_VER}/kind-linux-amd64"
sudo chmod +x /usr/local/bin/kind
```

### §4.3  Terraform / OpenTofu

```bash
# OpenTofu (open-source fork; preferred unless your org mandates Terraform):
curl -fsSL https://get.opentofu.org/install-opentofu.sh -o /tmp/install-opentofu.sh
chmod +x /tmp/install-opentofu.sh
sudo /tmp/install-opentofu.sh --install-method deb

# Optional Terraform from HashiCorp:
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/hashicorp.gpg
echo "deb [signed-by=/etc/apt/keyrings/hashicorp.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
  | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install -y terraform
```

### §4.4  Docker (official repo, not docker.io)

```bash
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo usermod -aG docker "$USER"
# Log out and back in for the group to apply, then verify:
docker run --rm hello-world
```

### §4.5  Python via `uv`

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
# uv installs to ~/.local/bin — already on PATH on Ubuntu.
uv --version
# Project use: `uv venv .venv && uv pip install -r requirements.txt`
```

### §4.6  Node via `fnm`

```bash
curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell
# Add to ~/.bashrc (or ~/.config/sway/config env vars):
echo 'eval "$(fnm env --use-on-cd)"' >> ~/.bashrc
exec bash
fnm install --lts
fnm default lts-latest
node --version
```

### §4.7  VS Code (official Microsoft .deb repo)

```bash
wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor | sudo tee /etc/apt/keyrings/packages.microsoft.gpg > /dev/null
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" \
  | sudo tee /etc/apt/sources.list.d/vscode.list
sudo apt update && sudo apt install -y code
```

### §4.8  Claude Code

```bash
# Claude Code is published as @anthropic-ai/claude-code on npm; needs Node:
npm install -g @anthropic-ai/claude-code
claude --version
# First `claude` invocation will walk you through OAuth login.
```

---

## §5  KVM + virt-manager + Windows 11 VM

### §5.1  Install the virtualization stack

```bash
sudo apt install -y \
  qemu-kvm libvirt-daemon-system libvirt-clients virt-manager \
  bridge-utils ovmf swtpm swtpm-tools

sudo usermod -aG libvirt,kvm "$USER"
sudo systemctl enable --now libvirtd

# Verify:
virt-host-validate
# Should print PASS for kvm, libvirt, IOMMU. Warnings about cgroups are usually fine.
```

### §5.2  Get a Windows 11 ISO

You already have a Windows 11 install USB from §0.2 — copy the ISO from there, or download fresh from `microsoft.com/software-download/windows11`. Place at `~/iso/Win11.iso`.

### §5.3  Create the VM

Easiest path: open **virt-manager** (`virt-manager` from a terminal) → "Create a new virtual machine" → Local install media → point at `~/iso/Win11.iso`.

Key settings for Win11:
- **Firmware**: UEFI → choose `OVMF_CODE_4M.secboot.fd` (Secure Boot capable)
- **TPM**: in VM details → Add hardware → TPM → Backend: `Emulated`, Model: `TIS`, Version: `2.0` (this uses swtpm)
- **CPU**: at least 4 vCPUs, expose host CPU features (`host-passthrough`)
- **RAM**: 8 GB minimum
- **Disk**: 80 GB qcow2 (sparse — only grows as used)
- **Network**: default NAT
- **Display**: SPICE + QXL or virtio-gpu

CLI alternative if you prefer:

```bash
virt-install \
  --name win11 \
  --memory 8192 --vcpus 4,cpuset=auto \
  --cpu host-passthrough \
  --os-variant win11 \
  --disk path=$HOME/vms/win11.qcow2,size=80,format=qcow2,bus=virtio \
  --cdrom $HOME/iso/Win11.iso \
  --boot uefi,firmware=efi,firmware.feature0.name=secure-boot,firmware.feature0.enabled=yes \
  --tpm backend.type=emulator,backend.version=2.0,model=tpm-tis \
  --network network=default,model=virtio \
  --graphics spice \
  --video qxl
```

### §5.4  Activate + baseline snapshot

Inside the booted Win11:
1. Sign in with the Microsoft account you linked in §0.1 — digital entitlement *may* auto-recognize.
2. If not: *Settings → System → Activation → Change product key* → paste the key from §0.1. If online activation refuses, run *Activation troubleshooter*. If that fails, *phone activation* via `slui 4`.
3. Update Windows, install your essentials (Edge/Chrome, whatever else).
4. Shut down (don't hibernate).
5. Snapshot the clean state:

```bash
virsh snapshot-create-as --domain win11 \
  --name "clean-activated" \
  --description "Win11 Pro fresh + activated, no work data"
virsh snapshot-list --domain win11
```

To roll back any time: `virsh snapshot-revert --domain win11 --snapshotname clean-activated`.

---

## §6  Run the migration restore

Plug in the USB with `pair-coder-migration/`, copy it somewhere on disk, then:

```bash
cd ~/Downloads/pair-coder-migration   # wherever you put it
chmod +x restore.sh
./restore.sh                          # default target: ~/projects/pair-coder
# Or: ./restore.sh ~/code/pair-coder
```

The script will:
1. Verify prereqs (git, python3, unzip; warn if claude/uv missing).
2. Clone the repo to the target path, checkout `feature/docs-polish`.
3. Extract `project-state.zip` (restores `.env`, `docs/`, `logs/`, `state/`, `workspace/`).
4. Extract `claude-state.zip` to `~/.claude/`.
5. Compute the Linux project slug (`-home-<user>-projects-pair-coder`) and rename the bundled Windows slug dir.
6. Install `.claude-settings-starter.json` as `~/.claude/settings.json` (if you don't already have one).
7. `uv venv` + install requirements (falls back to `python3 -m venv` if `uv` missing).
8. Run `pytest -q` as a smoke test.

Re-authenticate Claude Code on first run — credentials are machine-bound; everything else (memory, transcripts, settings, plans) carries over from the laptop.

---

## §7  Tighten Claude Code permissions (knob #3 from the architecture chat)

The starter `~/.claude/settings.json` written by `restore.sh` allowlists read-only inspection (git status/diff, ls, kubectl get, docker ps, aws sts get-caller-identity, etc.) and denies the highest-blast-radius patterns (`rm -rf ~`, `curl … | sh`, `git push --force`, `kubectl delete`, `terraform destroy`, `aws iam delete`, etc.). Everything else prompts.

After ~1 week of real work, run `/fewer-permission-prompts` inside Claude Code — it scans your transcripts and proposes additional safe allowlist entries based on what you actually used. Iterate from there.

**Never** use `--dangerously-skip-permissions`. That's the one switch that bypasses everything.

---

## §8  Backups

You have snapper snapshots for "I broke something this hour." For "my SSD died" you also want offsite:

```bash
# btrbk: Btrfs send/receive to an external drive (incremental, fast):
sudo apt install -y btrbk
# Config: /etc/btrbk/btrbk.conf — point at /mnt/external for the target.

# Or restic for encrypted cloud backups (S3, B2, etc.):
sudo apt install -y restic
restic init --repo s3:s3.amazonaws.com/your-bucket/pair-coder
# Then cron a nightly restic backup of ~/projects and ~/.claude.
```

Pick one. Don't skip both.

---

## Appendix A: Recovering from a Btrfs snapshot

If `apt full-upgrade` breaks the system or an agent eats your config:
1. Reboot → at GRUB pick "Ubuntu snapshots" → select a timestamp before the breakage → boot.
2. From the snapshot, `snapper rollback` makes it the new default.
3. Reboot again — you're back.

`snapper list` shows everything; `snapper undochange <N>..<M>` undoes a specific change.

## Appendix B: Quick reference of installed tools

| Category | Tool | Why |
|---|---|---|
| Distro | Ubuntu 24.04 LTS minimal | dev/prod parity, 5-year support |
| WM | Sway (Wayland) | Tiling, keyboard-driven, modern |
| Shell login | greetd + tuigreet | TUI, minimal, fast |
| FS | Btrfs + subvolumes + snapper | Snapshot-based rollback |
| Encryption | LUKS2 (argon2id) | Modern, fast |
| Containers | Docker CE (official repo) | Broadest ecosystem |
| Virt | KVM + libvirt + virt-manager + swtpm | Win11 VM with TPM 2.0 |
| K8s | kubectl, helm, k9s, kind | Daily SRE work |
| Cloud | AWS CLI v2 | Primary cloud |
| IaC | OpenTofu (+ optional Terraform) | Drift-free infra |
| Python | uv | Fast, modern, reproducible |
| Node | fnm | Fast version manager |
| Editor | VS Code (official .deb) | Daily driver |
| Agent | Claude Code (npm) | Product-building copilot |
| Backup | snapper (local) + btrbk or restic (offsite) | Two-layer defense |
