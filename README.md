# Installing VMware Workstation Pro (Fedora)
1. Download **VMware Workstation Pro** from Broadcom.

2. Make the downloaded `.bundle` installer executable:
```
chmod +x ~/Downloads/VMware-Workstation-Full-*.x86_64.bundle
```

3. Update your system:
```
sudo dnf update
```

4. Reboot your system:
```
sudo reboot
```

5. Install required dependencies:
```
sudo dnf install gcc make patch kernel-devel kernel-headers wget mokutil openssl
```

6. Run the VMware installer:
```
~/Downloads/VMware-Workstation-Full-*.x86_64.bundle
```

# VMware Host Modules

This repository automatically **patches, builds, installs, and optionally signs** the VMware host modules `vmmon` and `vmnet` so they work with **newer Linux kernels**.

These modules are required for **VMware Workstation Pro** to run virtual machines.

> [!WARNING]
> The patched `vmnet` module bricks `lshw`'s network probation. One solution is to pass `-disable network` as a parameter to `lshw` if you have nothing to do with networking. See [this bug report in Ubuntu Launchpad](https://bugs.launchpad.net/ubuntu/+source/lshw/+bug/2069649) for more info.

---

# Requirements

- VMware Workstation Pro installed
- Kernel headers / kernel-devel for the running kernel
- `mokutil` (only required if Secure Boot is enabled)

---

# Installation

Clone the repository:
```
git clone https://github.com/dcoffin88/vmware-host-modules
cd vmware-host-modules
```

Make the script executable:
```
chmod +x vmware-fix.sh
```

Run the first step:
```
./vmware-fix.sh first
```

This will:

- extract the VMware module sources
- apply kernel compatibility patches
- build and install the modules

If **Secure Boot is disabled**, the modules will load automatically and you are finished.

---

## Secure Boot users

If **Secure Boot is enabled**, the script will prompt you to enroll a Machine Owner Key (MOK).

After reboot and enrolling the key in the blue **MOK Manager** screen, run:
```
./vmware-fix.sh second
```

This will:

- sign the modules
- refresh module dependencies
- load the modules

---

> [!WARNING]
> If the build fails, your kernel may be **too new or too old** for the current patches.

---

# Credits

- **Broadcom** for VMware Workstation Pro for Linux
- **[@kurtbahartr](https://github.com/kurtbahartr)** for [their vmware-host-modules work](https://github.com/kurtbahartr/vmware-host-modules)
- **[@mkubecek](https://github.com/mkubecek)** for [their vmware-host-modules work](https://github.com/mkubecek/vmware-host-modules)
- **[@julianxhokaxhiu](https://github.com/julianxhokaxhiu)** for maintaining the [`vmware-workstation` AUR package](https://aur.archlinux.org/packages/vmware-workstation)
