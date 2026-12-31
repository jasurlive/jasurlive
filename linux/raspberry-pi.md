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
    listen 80 default_server;

    root /home/pi/www/myreactapp/dist;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }
}
```

### 3. Let Nginx enter your home (once)

```bash
chmod o+x /home/pi
```

### 4. Remove the default site and reload

```bash
sudo rm /etc/nginx/sites-enabled/default
sudo nginx -t && sudo systemctl reload nginx
```

### 5. Open

- On the Pi: `http://localhost`
- Local network: `http://PI_IP`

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
| Socket.IO 400 or 403 | Allow `http://localhost` (raisweb) and `http://PI_IP` in the backend's Socket.IO CORS origins |
| Socket.IO 400 "Session ID unknown" | Run the backend with 1 worker |
| WebSocket fails | `Upgrade` and `Connection` lines are missing |

### 7. Show it fullscreen with raisweb

Install:

```bash
git clone https://github.com/RaisLinux/raisweb.git ~/www/raisweb
~/www/raisweb/install.sh
```

Test from a TTY, not over SSH:

```bash
cage -s -- ~/.local/bin/raisweb localhost
```

`Ctrl+Alt+Backspace` quits. Add `-d` after `raisweb` to see console errors.

Start on boot, no desktop, auto login on tty1:

```bash
sudo raspi-config nonint do_boot_behaviour B2
nano ~/.profile
```

Add at the end:

```bash
[ "$(tty)" = /dev/tty1 ] && exec cage -s -- "$HOME/.local/bin/raisweb" localhost
```

```bash
sudo reboot
```

To get out, press `Ctrl+Alt+F2` and log in. To stop it for good, delete that line. Desktop back: `sudo raspi-config nonint do_boot_behaviour B4`

### Notes

- New build: just refresh the page
- 403 or 500: wrong `root`, or step 3 was skipped
- No API? Skip Nginx: `cage -- raisweb /home/pi/www/myreactapp/dist`
