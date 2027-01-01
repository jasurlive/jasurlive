# Host a React dist on Raspberry Pi OS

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
sudo nano /etc/nginx/myapps/myreactapp
```

```nginx
server {
    listen 1111;

    root /home/pi/www/myreactapp/dist;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }
}
```

`1111` is the port. Use any free one above 1024. Check that it's free (no output = free): `sudo ss -tlnp | grep :1111`

### 3. Let Nginx enter your home (once)

```bash
chmod o+x /home/pi
```

### 4. Reload

```bash
sudo nginx -t && sudo systemctl reload nginx
```

### 5. Open

- On the Pi: `http://localhost:1111`
- Local network: `http://PI_IP:1111`

### 6. Fix API and Socket.IO

Let Nginx pass both to the backend. Add this inside `server { }`, above `location /`:

```nginx
    location /api/ {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host $http_host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location /socket.io/ {
        proxy_pass http://127.0.0.1:8000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $http_host;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
```

Replace `8000` with your backend port. Backend on another machine: use its IP instead of `127.0.0.1`. No `/` after the port, or Nginx cuts `/api/` off the URL.

In React, don't write `localhost:8000`. On another device, `localhost` means that device, not the Pi:

```js
fetch('/api/users')
const socket = io()
```

Build again, then:

```bash
sudo nginx -t && sudo systemctl reload nginx
```

| Problem | Fix |
|---|---|
| 502 | Backend is not running, or wrong port |
| API returns HTML | `/api/` block is missing, or the URL doesn't start with `/api/` |
| API 404 | Backend routes don't start with `/api/`. Use `proxy_pass http://127.0.0.1:8000/;` to cut it off |
| CORS error | React still calls the full backend URL. Use `/api/...` and `io()` |
| Socket.IO 400 or 403 | Allow `http://localhost:1111` (raisweb) and `http://PI_IP:1111` in the backend's Socket.IO CORS origins |
| Socket.IO 400 "Session ID unknown" | Run the backend with 1 worker |
| WebSocket fails | `Upgrade` and `Connection` lines are missing |

### 7. Show it fullscreen with raisweb

Install:

```bash
git clone https://github.com/RaisLinux/raisweb.git ~/www/raisweb
~/www/raisweb/install.sh
```

It also installs cage, and `rw` is short for `raisweb`. Without a desktop it starts cage by itself.

Update later: `git -C ~/www/raisweb pull && ~/www/raisweb/install.sh`

Test from a TTY, not over SSH:

```bash
rw -s localhost:1111
```

`rw: command not found`: log out and in again, or use `~/.local/bin/rw`.

| Key or option | |
|---|---|
| `Ctrl+Shift+R` | Reload without the cache |
| `Ctrl+Shift+Backspace` | Quit |
| `-s` | Allow `Ctrl+Alt+F2` to switch terminals. Leave it out on a public kiosk |
| `-d` | Print console errors |
| `-z 1.5` | Page size |
| `-p` | Keep no logins or site data |

Read console errors while the page is open:

```bash
rw -s -d localhost:1111 2>&1 | tee ~/rw.log
```

Then press `Ctrl+Alt+F2`, log in, and run `tail -f ~/rw.log`.

Start on boot, no desktop, auto login on tty1:

```bash
sudo raspi-config nonint do_boot_behaviour B2
nano ~/.profile
```

Add at the end:

```bash
[ "$(tty)" = /dev/tty1 ] && exec "$HOME/.local/bin/rw" -s localhost:1111
```

```bash
sudo reboot
```

To get out, press `Ctrl+Alt+F2` and log in (needs `-s`). To stop it for good, delete that line. Desktop back: `sudo raspi-config nonint do_boot_behaviour B4`

### Notes

- New build: press `Ctrl+Shift+R`
- 403 or 500: wrong `root`, or step 3 was skipped
- No API? Skip Nginx: `rw -s ~/www/myreactapp/dist`
