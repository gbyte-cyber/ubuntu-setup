# Kubuntu workstation setup — for an SRE who builds with Claude

A two-phase setup. **Phase A** is a short list of commands you type by hand to get
from a blank disk to a working KDE desktop with Claude Code logged in. **Phase B**
is everything else — you paste one prompt and Claude Code does it while you watch.

> **Why Kubuntu, not manual Sway/Btrfs/LUKS?**
> The earlier playbook hand-built LUKS2 + Btrfs subvolumes + debootstrap + GRUB. It
> works, but GRUB can't unlock `argon2id` LUKS2, and every misstep meant a LiveUSB
> rescue. Kubuntu's graphical installer does encryption, partitioning, EFI, and GRUB
> **correctly and bootably** in six clicks. Sway, Btrfs, KVM, and the SRE toolchain
> are all added *afterward* from a working desktop — see Phase B.

---

## Phase A — by hand (blank disk → working desktop + Claude Code)

### A1. Make the install USB (on any working machine)

1. Download **Kubuntu 24.04 LTS** ISO from `kubuntu.org/getkubuntu`.
2. Write it with **Rufus** (`rufus.ie`) or **balenaEtcher** — accept defaults.

### A2. BIOS/UEFI (one reboot into firmware: Del / F2)

Enable: **Virtualization (VT-x/AMD-V)**, **TPM 2.0**. Leave **Secure Boot ON**.
Set **CSM/Legacy = off** (pure UEFI). Save and boot the USB.

### A3. Install Kubuntu (graphical installer — no typing)

Boot USB → **Install Kubuntu**. Click through:

1. Language, keyboard, connect WiFi.
2. **Normal installation**. Tick *“Download updates”* and *“Install third-party software.”*
3. **Erase disk and install Kubuntu.**
4. ✅ **Optional basic security:** tick *“Encrypt the new Kubuntu installation.”*
   Set a passphrase you won't lose. (This is installer-managed LUKS — it **boots fine**,
   unlike the manual path. Skip the tick if you'd rather have no disk encryption.)
5. Set hostname + your user (`jgonzalez`) + password. Tick *“Require password to log in.”*
6. Install → **Restart** → remove USB.

You boot to the SDDM login screen, then the KDE Plasma desktop. Firefox is already installed.

### A4. First commands (open **Konsole** from the app menu)

```bash
sudo apt update
sudo apt install -y git nodejs npm
sudo npm install -g @anthropic-ai/claude-code
```

### A5. Log in to Claude Code

```bash
claude
```

It prints a login URL. Firefox is already on the system — paste the URL, authorize,
done. (If the version of Claude Code complains Node is too old, see *Phase B note 1*.)

### A6. Get the playbook and hand off

```bash
git clone https://github.com/gbyte-cyber/ubuntu-setup ~/ubuntu-setup
cd ~/ubuntu-setup
claude
```

Then paste the **Phase B bootstrap prompt** below. That's the end of hand-typing.

---

## Phase B — paste this into Claude Code

```
You are configuring a fresh Kubuntu 24.04 (KDE Plasma) workstation for an SRE/DevOps
engineer who builds products with Claude's help. The OS is already installed, booting,
and on a working KDE desktop. This repo (~/ubuntu-setup) has the task reference below.

HARD GUARDRAILS — do not cross these without asking me first:
- NEVER modify GRUB, the EFI partition, /etc/default/grub, the bootloader, or run
  grub-install / efibootmgr. The installer configured boot correctly. Leave it alone.
- NEVER change SDDM or the display-manager config in a way that could prevent login.
- NEVER reformat, repartition, or run cryptsetup/mkfs on any disk.
- NEVER run rm -rf on a path outside the project workspace.
- Install one logical group at a time, verify it works, then move on. If a package is
  missing or a repo URL changed, adapt (apt → upstream .deb → build from source) — but
  do not touch boot/disk/login to fix it.

Do these in order, verifying each before the next:
1. SRE toolchain: AWS CLI v2, kubectl, helm, k9s, kind, OpenTofu, Docker CE, uv, fnm,
   VS Code. (Reference commands in SETUP.md “Toolchain reference”.)
2. KVM + virt-manager + swtpm, ready for a Windows 11 VM (don't create the VM yet —
   tell me when the stack is ready and I'll supply the ISO).
3. Restore pair-coder project state: run ~/ubuntu-setup/restore.sh once I confirm the
   backup drive is mounted (the *.zip bundles are not in this repo — I'll provide them).
4. Install the least-privilege Claude Code settings.json from
   .claude-settings-starter.json (only if I don't already have one).

OPTIONAL, only if I ask: Sway as a second session alongside KDE, Btrfs snapshots,
offsite backups. Don't start these unprompted.

Confirm you understand the guardrails, then begin with step 1.
```

---

## Toolchain reference (Claude executes these in Phase B)

> These are the same commands as the old §4–§5, kept as a reference for Claude. You do
> not type these by hand.

**Note 1 — Node version:** Ubuntu's `nodejs` is 18.x, fine for Claude Code. If a future
release needs newer: `curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -`
then `sudo apt install -y nodejs`.

### AWS CLI v2
```bash
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
cd /tmp && unzip -q awscliv2.zip && sudo ./aws/install && aws --version
```

### kubectl, helm, k9s, kind
```bash
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.31/deb/Release.key \
  | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.31/deb/ /' \
  | sudo tee /etc/apt/sources.list.d/kubernetes.list
curl https://baltocdn.com/helm/signing.asc | sudo gpg --dearmor -o /etc/apt/keyrings/helm.gpg
echo "deb [signed-by=/etc/apt/keyrings/helm.gpg] https://baltocdn.com/helm/stable/debian/ all main" \
  | sudo tee /etc/apt/sources.list.d/helm.list
sudo apt update && sudo apt install -y kubectl helm jq

K9S_VER=$(curl -fsSL https://api.github.com/repos/derailed/k9s/releases/latest | jq -r .tag_name)
curl -fsSL "https://github.com/derailed/k9s/releases/download/${K9S_VER}/k9s_Linux_amd64.tar.gz" \
  | sudo tar -xz -C /usr/local/bin k9s
KIND_VER=$(curl -fsSL https://api.github.com/repos/kubernetes-sigs/kind/releases/latest | jq -r .tag_name)
sudo curl -fsSL -o /usr/local/bin/kind "https://kind.sigs.k8s.io/dl/${KIND_VER}/kind-linux-amd64"
sudo chmod +x /usr/local/bin/kind
```

### OpenTofu (+ optional Terraform)
```bash
curl -fsSL https://get.opentofu.org/install-opentofu.sh -o /tmp/i.sh
chmod +x /tmp/i.sh && sudo /tmp/i.sh --install-method deb
```

### Docker CE (official repo)
```bash
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo usermod -aG docker "$USER"   # log out/in for group to apply
```

### uv (Python) + fnm (Node)
```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell
echo 'eval "$(fnm env --use-on-cd)"' >> ~/.bashrc
```

### VS Code
```bash
wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor \
  | sudo tee /etc/apt/keyrings/packages.microsoft.gpg > /dev/null
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" \
  | sudo tee /etc/apt/sources.list.d/vscode.list
sudo apt update && sudo apt install -y code
```

### KVM + virt-manager + swtpm (stack only)
```bash
sudo apt install -y qemu-kvm libvirt-daemon-system libvirt-clients virt-manager \
  bridge-utils ovmf swtpm swtpm-tools
sudo usermod -aG libvirt,kvm "$USER"
sudo systemctl enable --now libvirtd
virt-host-validate    # expect PASS for kvm/libvirt
```

Windows 11 VM (later, in virt-manager): UEFI firmware `OVMF_CODE_4M.secboot.fd`,
add TPM (Emulated, TIS, v2.0), 4+ vCPU host-passthrough, 8 GB RAM, 80 GB qcow2, NAT.
Activate with the key/MSA from the old Windows install, then snapshot `clean-activated`.

---

## Optional: Sway as a second session (only if you want it)

KDE stays your default. To *also* have Sway available at the login screen:

```bash
sudo apt install -y sway swaybg swayidle swaylock waybar foot wofi \
  xwayland grim slurp wl-clipboard dunst
mkdir -p ~/.config/sway && cp /etc/sway/config ~/.config/sway/config
```

Log out → at the SDDM login screen, pick the session (gear/menu) → **Sway**. No greetd,
no tuigreet — SDDM already lists every installed session. `Super+Enter` = foot terminal,
`Super+D` = wofi launcher.

---

## Restore pair-coder (Phase B step 3)

The gitignored project + Claude state live in `project-state.zip` and `claude-state.zip`
(**not** in this public repo — they hold `.env` keys and `~/.claude/.credentials.json`).
Copy them next to `restore.sh` from your backup drive, then:

```bash
cd ~/ubuntu-setup
./restore.sh                 # default target ~/projects/pair-coder
```

It clones the repo, extracts both zips, renames the Claude project slug to the Linux
path, installs the venv, and runs `pytest -q`. Re-authenticate Claude Code once
afterward (credentials are machine-bound); memory/transcripts/settings carry over.

---

## Security (basic, deliberately)

- **Disk:** installer LUKS (Phase A3 step 4) if you ticked it — that's your at-rest layer.
- **Login:** password required (A3 step 5).
- **Firewall:** `sudo apt install -y ufw && sudo ufw enable` (denies inbound by default).
- **Claude Code (knob that matters most):** `restore.sh` installs a least-privilege
  `~/.claude/settings.json` — read-only inspection allowed, high-blast-radius commands
  (`rm -rf ~`, `git push --force`, `kubectl delete`, `terraform destroy`, `aws iam delete`,
  `curl … | sh`) denied, everything else prompts. After a week of real use, run
  `/fewer-permission-prompts` to widen the allowlist based on what you actually ran.
  **Never** use `--dangerously-skip-permissions`.

---

## Appendix: preserve the old Windows 11 license (do before wiping the desktop)

```powershell
# Link Windows to your Microsoft account first (Settings → Accounts), then:
(Get-CimInstance -ClassName SoftwareLicensingService).OA3xOriginalProductKey  # save this
slmgr.vbs /dli   # RETAIL/VOLUME = transferable to a VM; OEM = tied to hardware
```

Reuse this key (or the MSA digital entitlement) when you activate the Windows 11 VM.
