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
nano /etc/ssh/sshd_config.d/00-hardening.conf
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

### 3. Verify the settings are active

```
sshd -T | grep -E "passwordauthentication|permitrootlogin|kbdinteractive"
```

You should see `passwordauthentication no`, `permitrootlogin prohibit-password`, and `kbdinteractiveauthentication no`.

Note: the file is named `00-` so it loads before `50-cloud-init.conf`, which often sets `PasswordAuthentication yes` on DigitalOcean Ubuntu droplets. SSH uses the first value it reads, so a `99-` file can be silently ignored.

To test from your Mac that password login is really off:

```
ssh -o PubkeyAuthentication=no root@YOUR_DROPLET_IP
```

`Permission denied (publickey)` means you're locked down.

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

## Part E: Add another computer

Password login is off, so a new Mac can't use `ssh-copy-id`. Add its key from a Mac that already has access.

### Option 1 (recommended): one key per Mac

On the new Mac, create a key:

```
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_droplet -C "macbook-droplet"
```

Show the public key and copy it:

```
cat ~/.ssh/id_ed25519_droplet.pub
```

On your original Mac, log in and append it to the droplet:

```
ssh mydroplet
echo "PASTE_NEW_PUBLIC_KEY_HERE" >> ~/.ssh/authorized_keys
```

On the new Mac, add the same `~/.ssh/config` block from Part A, step 5, so `ssh mydroplet` works there too.

If a Mac is ever lost, delete just its line from `~/.ssh/authorized_keys` on the droplet and the other Macs keep working.

### Option 2: reuse the same key

Open the encrypted .dmg on the new Mac and follow Part D. This is simpler, but one key now lives on two machines, so losing either one means replacing the key everywhere.

### If you lose access to every Mac

Log in through the DigitalOcean web console (Droplet, then Access, then Launch Droplet Console) and add a new public key to `~/.ssh/authorized_keys`.

## Security notes

- Knowing `root@YOUR_DROPLET_IP` isn't enough to log in. The private key never leaves your Mac.
- Never share, paste, or commit the private key. Only the `.pub` file is safe to share.
- Use a passphrase on the key, and turn on 2FA for your DigitalOcean account.
- Optional extras: `ufw` to limit open ports, `fail2ban` to block repeated failed attempts, and a non-root sudo user.

## Quick reference

| Task | Command |
|---|---|
| Log in | `ssh mydroplet` |
| Check key exists | `ls ~/.ssh/id_ed25519_droplet*` |
| Test SSH config on droplet | `sshd -t` |
| Restart SSH on droplet | `systemctl restart ssh` |
| Verify hardening is active | `sshd -T \| grep -E "passwordauthentication\|permitrootlogin"` |
| Copy private key to clipboard | `pbcopy < ~/.ssh/id_ed25519_droplet` |
