# Pi-scripts

# 📦 Pi Auto‑Update on SSH Login

A lightweight, event‑driven system for Raspberry Pi that automatically runs system updates whenever an SSH session begins — without slowing down login — and notifies the user if a reboot is required.

This project uses:

- A modular update script  
- A systemd user service  
- A systemd target triggered by SSH login  
- A reboot‑required notification surfaced on next login  

It’s safe, introspectable, and easy to extend.

---

## 🚀 Features

- **Automatic apt update & upgrade** on every SSH login  
- **Non‑blocking** — updates run in the background  
- **Reboot required detection** using `/var/run/reboot-required`  
- **Login‑time notification** if a reboot is needed  
- **Systemd‑based orchestration** for clean, observable behavior  
- **Easy one‑liner installation**  

---

## 🛠 Installation

SSH into your Raspberry Pi and run:

```bash
curl -sSL https://raw.githubusercontent.com/ClickSkyFade/Pi-scripts/main/pi-autoupdate.sh | sudo bash

