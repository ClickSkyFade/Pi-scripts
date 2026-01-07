#!/bin/bash
set -e

echo "=== Installing SSH-triggered auto-update system ==="

USER_HOME=$(eval echo "~$SUDO_USER")
USER_NAME=$SUDO_USER

if [ -z "$USER_NAME" ]; then
    echo "Please run this script with sudo, e.g.: sudo bash install-ssh-auto-update.sh"
    exit 1
fi

echo "Using user: $USER_NAME"
echo "Home directory: $USER_HOME"

# ---------------------------------------------------------
# 1. Create update script
# ---------------------------------------------------------
echo "Creating /usr/local/bin/pi-auto-update.sh..."

cat << 'EOF' | sudo tee /usr/local/bin/pi-auto-update.sh > /dev/null
#!/bin/bash
set -e

LOGFILE="$HOME/.ssh/reboot-notice"

echo "[pi-auto-update] Starting update at $(date)"

apt-get update -y
apt-get upgrade -y

echo "[pi-auto-update] Update complete at $(date)"

# Check if reboot is required
if [ -f /var/run/reboot-required ]; then
    echo "********************************************************" > "$LOGFILE"
    echo " A system reboot is required to complete updates." >> "$LOGFILE"
    echo " Run: sudo reboot" >> "$LOGFILE"
    echo "********************************************************" >> "$LOGFILE"
else
    rm -f "$LOGFILE" 2>/dev/null || true
fi
EOF

sudo chmod +x /usr/local/bin/pi-auto-update.sh

# ---------------------------------------------------------
# 2. Create systemd user service
# ---------------------------------------------------------
echo "Creating user systemd service..."

sudo -u "$USER_NAME" mkdir -p "$USER_HOME/.config/systemd/user"

cat << 'EOF' | sudo -u "$USER_NAME" tee "$USER_HOME/.config/systemd/user/pi-auto-update.service" > /dev/null
[Unit]
Description=Run apt update/upgrade when SSH session starts

[Service]
Type=oneshot
ExecStart=/usr/local/bin/pi-auto-update.sh
EOF

# ---------------------------------------------------------
# 3. Create systemd user target
# ---------------------------------------------------------
echo "Creating ssh-login.target..."

cat << 'EOF' | sudo -u "$USER_NAME" tee "$USER_HOME/.config/systemd/user/ssh-login.target" > /dev/null
[Unit]
Description=Target triggered when an SSH session starts
EOF

# ---------------------------------------------------------
# 4. Create systemd system service template
# ---------------------------------------------------------
echo "Creating /etc/systemd/system/ssh-session@.service..."

cat << EOF | sudo tee /etc/systemd/system/ssh-session@.service > /dev/null
[Unit]
Description=SSH session for %i
After=network.target

[Service]
Type=oneshot
ExecStart=/bin/loginctl enable-linger %i
ExecStart=/bin/systemctl --user start ssh-login.target
User=%i
EOF

# ---------------------------------------------------------
# 5. Update SSHD config
# ---------------------------------------------------------
echo "Ensuring AcceptEnv SSH_CONNECTION is set in sshd_config..."

if ! grep -q "^AcceptEnv SSH_CONNECTION" /etc/ssh/sshd_config; then
    echo "AcceptEnv SSH_CONNECTION" | sudo tee -a /etc/ssh/sshd_config > /dev/null
fi

sudo systemctl restart ssh

# ---------------------------------------------------------
# 6. Enable user service + lingering
# ---------------------------------------------------------
echo "Enabling lingering for $USER_NAME..."
sudo loginctl enable-linger "$USER_NAME"

echo "Enabling pi-auto-update.service..."
sudo -u "$USER_NAME" systemctl --user enable pi-auto-update.service

echo "Linking service to ssh-login.target..."
sudo -u "$USER_NAME" systemctl --user add-wants ssh-login.target pi-auto-update.service

# ---------------------------------------------------------
# 7. Add reboot notice display to .bashrc
# ---------------------------------------------------------
echo "Adding reboot-notice display to .bashrc..."

if ! grep -q "reboot-notice" "$USER_HOME/.bashrc"; then
    cat << 'EOF' | sudo -u "$USER_NAME" tee -a "$USER_HOME/.bashrc" > /dev/null

# Show reboot notice if present
if [ -f "$HOME/.ssh/reboot-notice" ]; then
    cat "$HOME/.ssh/reboot-notice"
fi
EOF
fi
o
    
# ---------------------------------------------------------
# 8. Reload systemd
# ---------------------------------------------------------
echo "Reloading systemd..."
sudo systemctl daemon-reload

echo "=== Installation complete ==="
echo "Open a new SSH session to test the workflow."
