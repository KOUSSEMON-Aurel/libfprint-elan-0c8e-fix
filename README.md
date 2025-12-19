# Libfprint Driver Fix for Elan 04f3:0c8e

![Status](https://img.shields.io/badge/Status-Working-brightgreen) ![License](https://img.shields.io/badge/License-LGPL-blue) ![Device](https://img.shields.io/badge/Device-04f3:0c8e-orange)

Unofficial patch and installer to enable the **Elan Microelectronics Corp. Match-on-Chip Fingerprint Reader (USB ID `04f3:0c8e`)** on Linux.

This reader is commonly found on HP and other laptops but is not supported by the default `libfprint` drivers, causing enrollment errors (`0xff`) and verification failures.

> **Confirmed working on:** Arch Linux (Kernel 6.x)
> **Device:** 04f3:0c8e ELAN:ARM-M4

## 🚀 Features
- ✅ **Fixes Enrollment:** Solves the `0xff` command rejection error.
- ✅ **Fixes Verification:** Solves the "Verify No Match" / "Not Enrolled" bug.
- ✅ **PAM Integration:** Enables `sudo` and login with fingerprint.
- 📦 **One-Click Installer:** Automated script to patch and install.
- 🛡️ **Safe:** Checks hardware ID before installing.

## � Installation (Arch Linux)

This is the easiest method. The script handles dependencies, compilation, and PAM configuration.

```bash
# 1. Clone this repository
git clone https://github.com/YOUR_USERNAME/libfprint-elan-0c8e-fix.git
cd libfprint-elan-0c8e-fix

# 2. Run the installer
chmod +x install.sh
./install.sh

# 3. Enroll your finger (Use Index finger!)
fprintd-enroll
```

### Manual Installation (Other Distros)

If you are not on Arch, you can manually apply the patch:

1.  **Dependencies:** Ensure you have `meson`, `ninja`, `libusb`, `glib2`, `libfprint` (devel), `git`.
2.  **Clone Libfprint:**
    ```bash
    git clone https://gitlab.freedesktop.org/libfprint/libfprint.git
    cd libfprint
    ```
3.  **Apply Patch:** Replace `drivers/elanmoc2/elanmoc2.c` and `elanmoc2.h` with the files provided in the `src/` folder of this repo.
4.  **Build & Install:**
    ```bash
    meson setup build
    meson compile -C build
    sudo cp build/libfprint/libfprint-2.so.2.0.0 /usr/lib/
    sudo systemctl restart fprintd
    ```

## ⚠️ Known Limitations

1.  **Single Finger Verification:** The verification fix currently force-checks **Index 0** (the first enrolled finger).
    *   **Recommendation:** Use your main finger (e.g., Right Index) as your first enrollment.
2.  **USB Stability:** On some kernels, the device may time out after multiple rapid operations. A reboot or `usbreset` fixes it.

## 🔧 Technical Details (Why it was broken)

Extensive USB capturing and reverse engineering revealed two critical differences in the `0c8e` firmware compared to other Elan devices:

1.  **Mandatory WIPE_SENSOR:** This firmware rejects any enrollment command (`0xff 01`) unless a `WIPE_SENSOR` command (`40 ff 99`) is sent immediately before. We patched the state machine to force this transition.
2.  **Verify Command Format:** The standard `IDENTIFY` command (`0xff 03`) works on Windows but requires a preceding `GET_FINGER_INFO` loop. On Linux, sending the standard command results in a "Not Enrolled" response. We discovered that sending the **finger index explicitly** (`0xff 03 00`) works reliably without the full info loop.

*A detailed technical report (French) is available in `docs/TECHNICAL_REPORT_FR.md`.*

## ❓ Troubleshooting

**"No finger detected" during verify:**
Ensure you enrolled your finger properly. Try deleting (`fprintd-delete`) and enrolling again.

**"Device reported generic error"**:
The device might be stuck. Run:
```bash
sudo usbreset 04f3:0c8e
sudo systemctl restart fprintd
```

**Sudo still asks for password:**
Check `/etc/pam.d/system-auth` (or `/etc/pam.d/sudo` on Ubuntu). It should contain:
```
auth sufficient pam_fprintd.so
```

## 📜 License
This patch is based on the `elanmoc2` driver (LGPL-2.1).
Use at your own risk.
