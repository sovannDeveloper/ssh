# Droplet SSH Key Setup (Mac to DigitalOcean)

A step-by-step guide to creating an SSH key, logging in to your droplet, turning off password login, and keeping an encrypted backup of the key.

Replace `YOUR_DROPLET_IP` with your droplet's IP address everywhere it appears.

## Part A: On your Mac

### 1. Check whether the droplet key already exists

```
ls ~/.ssh/id_ed25519_droplet*
```

If you see `id_ed25519_droplet` and `id_ed25519_droplet.pub`, skip to step 3.

### 2. Create the key (only if it doesn't exist)

```
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_droplet -C "mac-mini-droplet"
```

Tip: set a passphrase when prompted. It protects the key if the file is ever copied.

### 3. Copy the public key to the droplet's root user

```
ssh-copy-id -i ~/.ssh/id_ed25519_droplet.pub root@YOUR_DROPLET_IP
```

### 4. Log in

```
ssh -i ~/.ssh/id_ed25519_droplet root@YOUR_DROPLET_IP
```

### 5. Make a short command

Open your SSH config:

```
nano ~/.ssh/config
```

Add this block:

```
Host mydroplet
    HostName YOUR_DROPLET_IP
    User root
    IdentityFile ~/.ssh/id_ed25519_droplet
    IdentitiesOnly yes
```

Save with Ctrl+O, Enter, then exit with Ctrl+X. From now on you can just type:

```
ssh mydroplet
```

## Part B: On the droplet (turn off password login)

**Before you start:** confirm that `ssh mydroplet` works with the key. Keep that session open while you make these changes, so you can't lock yourself out.

### 1. Create the hardening config

```
nano /etc/ssh/sshd_config.d/99-hardening.conf
```

Add:

```
PermitRootLogin prohibit-password
PasswordAuthentication no
KbdInteractiveAuthentication no
```

### 2. Test the config and restart SSH

```
sshd -t && systemctl restart ssh
```

Then open a second terminal and confirm `ssh mydroplet` still works before closing your original session.

## Part C: Back up the key

### Option 1: Copy the key to your clipboard

From Terminal on your Mac:

```
pbcopy < ~/.ssh/id_ed25519_droplet
```

Paste it straight into a password manager, then clear your clipboard.

### Option 2: Encrypted backup file on your Mac

Create an encrypted disk image (you'll be asked to set a password):

```
hdiutil create -size 10m -encryption -fs APFS -volname SSHBackup ~/Desktop/ssh-backup.dmg
```

Open the .dmg so it mounts at `/Volumes/SSHBackup`, then copy the keys in:

```
cp ~/.ssh/id_ed25519_droplet /Volumes/SSHBackup/
cp ~/.ssh/id_ed25519_droplet.pub /Volumes/SSHBackup/
```

Eject the volume when you're done, and store the .dmg somewhere safe (external drive or cloud storage is fine, since it's encrypted).

## Part D: Restore the key later

Open the .dmg, then copy the key back and lock down its permissions:

```
cp /Volumes/SSHBackup/id_ed25519_droplet ~/.ssh/
chmod 600 ~/.ssh/id_ed25519_droplet
```

If you also need the public key:

```
cp /Volumes/SSHBackup/id_ed25519_droplet.pub ~/.ssh/
```

## Quick reference

| Task | Command |
|---|---|
| Log in | `ssh mydroplet` |
| Check key exists | `ls ~/.ssh/id_ed25519_droplet*` |
| Test SSH config on droplet | `sshd -t` |
| Restart SSH on droplet | `systemctl restart ssh` |
| Copy private key to clipboard | `pbcopy < ~/.ssh/id_ed25519_droplet` |
