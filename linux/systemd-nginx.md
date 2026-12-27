# server setup shit

## 1. Systemd — Run any trash as service

### 1. Create service

```bash
sudo nano /etc/systemd/system/myservice.service
```

### 2. Add service config

```ini
[Unit]
Description=My Application
After=network.target

[Service]
User=jasurlive
WorkingDirectory=/home/jasurlive/code/myapp
ExecStart=/path/to/your/executable
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
```

Replace `User`, `WorkingDirectory` and `ExecStart` with your own superhero name

if django with `.venv` and daphne (or gunicorn):

```ini
WorkingDirectory=/home/jasurlive/code/myapp
ExecStart=/home/jasurlive/code/myapp/.venv/bin/daphne -b 127.0.0.1 -p 8000 config.asgi:application
```

`config` is the folder with `asgi.py`. Yes, the full path is required.

### 3. Reload systemd

```bash
sudo systemctl daemon-reload
```

### 4. Start and enable

```bash
sudo systemctl enable --now myservice
```

### Systemd commands

| Task | Command |
|---|---|
| Start | `sudo systemctl start myservice` |
| Stop | `sudo systemctl stop myservice` |
| Restart | `sudo systemctl restart myservice` |
| Status | `sudo systemctl status myservice` |
| Enable on boot | `sudo systemctl enable myservice` |
| Disable on boot | `sudo systemctl disable myservice` |
| Enable + start | `sudo systemctl enable --now myservice` |
| Disable + stop | `sudo systemctl disable --now myservice` |
| Live logs | `sudo journalctl -u myservice -f` |
| Last 100 logs | `sudo journalctl -u myservice -n 100` |

### 5. Edit service

```bash
sudo nano /etc/systemd/system/myservice.service
```

After editing, tell systemd, cause it is lazy:

```bash
sudo systemctl daemon-reload
sudo systemctl restart myservice
```

### 6. Completely remove service

```bash
sudo systemctl disable --now myservice
sudo rm /etc/systemd/system/myservice.service
sudo systemctl daemon-reload
```

---

## 2. Nginx — Host a front end app

One folder, one file per site: `/etc/nginx/myapps/`. No symlink shit.

### 1. Create folder (once)

```bash
sudo mkdir -p /etc/nginx/myapps
sudo nano /etc/nginx/nginx.conf
```

Add below `http {`:

```nginx
include /etc/nginx/myapps/*;
```

### 2. Create site

```bash
sudo nano /etc/nginx/myapps/YOURAPPNAME
```

Localhost, for an audience of one:

```nginx
server {
    listen 127.0.0.1:1111;
    server_name localhost;

    root /home/jasur/zerotohero/front/dist;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }
}
```

Local network with SSL, so the browser can call your own certificate dangerous:

```nginx
server {
    listen 1111 ssl;
    server_name 192.168.0.101;

    ssl_certificate /etc/ssl/certs/selfsigned.crt;
    ssl_certificate_key /etc/ssl/private/selfsigned.key;

    ssl_protocols TLSv1.2 TLSv1.3;

    root /home/jasurlive/code/trainlive-front/dist;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }
}
```

### 3. Start Nginx

```bash
sudo systemctl start nginx
```

### 4. Apply changes

```bash
sudo nginx -t && sudo systemctl reload nginx
```

### 5. Open

- Localhost: `http://localhost:1111`
- Local network: `https://192.168.0.101:1111`

### Nginx commands

| Task | Command |
|---|---|
| List sites | `ls /etc/nginx/myapps/` |
| Remove site | `sudo rm /etc/nginx/myapps/YOURNAME` |
| Start on boot | `sudo systemctl enable nginx` |
| Status | `sudo systemctl status nginx` |
| Loaded configuration | `sudo nginx -T` |
| Listening ports | `sudo ss -ltnp \| grep nginx` |
| Error log | `sudo tail -20 /var/log/nginx/error.log` |

### Notes

- Nginx loads every file in `myapps`, keep your backups somewhere else
- 403 or 500: wrong `root`. It's always the `root`. If it's somehow not, Nginx can't enter your home: `chmod o+x /home/YOURUSER`.

---

## 3. Cage — Kiosk mode

One app, fullscreen, no desktop.

### 1. Install

```bash
sudo pacman -S cage chromium
```

### 2. Test

Open a TTY with `Ctrl+Alt+F3`, log in and run:

```bash
cage -s -- chromium --kiosk --ozone-platform=wayland http://localhost:1111
```

### 3. Create service

```bash
sudo nano /etc/systemd/system/kiosk.service
```

```ini
[Unit]
Description=Cage kiosk
Wants=nginx.service
After=nginx.service systemd-user-sessions.service systemd-logind.service getty@tty1.service
Conflicts=getty@tty1.service

[Service]
User=jasurlive
PAMName=login
TTYPath=/dev/tty1
TTYReset=yes
TTYVHangup=yes
TTYVTDisallocate=yes
StandardInput=tty-fail
StandardOutput=journal
StandardError=journal
ExecStart=/usr/bin/cage -s -- /usr/bin/chromium --kiosk --ozone-platform=wayland --no-first-run --noerrdialogs --disable-session-crashed-bubble http://localhost:1111
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
```

Replace `User` and the URL.

### 4. Start on boot

```bash
sudo systemctl daemon-reload
sudo systemctl disable getty@tty1
sudo systemctl enable nginx kiosk
sudo reboot
```

If you have a login screen (sddm, gdm), disable it before rebooting: `sudo systemctl disable display-manager`

### 5. Exit kiosk

Press `Ctrl+Alt+F2`, log in and run:

```bash
sudo systemctl disable --now kiosk
sudo systemctl enable --now getty@tty1
```

Bring the login screen back: `sudo systemctl enable --now sddm`

### Kiosk commands

| Task | Command |
|---|---|
| Restart | `sudo systemctl restart kiosk` |
| Status | `sudo systemctl status kiosk` |
| Live logs | `sudo journalctl -u kiosk -f` |

### Notes

- Black screen: check the logs
- Public kiosk: remove `-s` to block TTY switching, but set up SSH first
