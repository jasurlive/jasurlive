# Server Setup Guide

## 1. Systemd — Run Any Application as a Service

Systemd manages background applications and keeps them running automatically.

### 1. Create service

```bash
sudo nano /etc/systemd/system/myservice.service
```

### 2. Add service configuration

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

Replace `WorkingDirectory` and `ExecStart` with your application's actual paths and startup command.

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

After editing:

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

### Notes

- `myservice` is the service name; use your own name.
- `ExecStart` must contain the actual executable or startup command.
- `WorkingDirectory` specifies the application's working directory.
- `Restart=always` automatically restarts the application when it exits.
- Systemd can manage Python, Node.js, Go, Java, shell scripts, and other applications.

-
----------------------------------------------------------------------------
-

## 2. Nginx — Host a Frontend Project

### 1. Create configuration

```bash
sudo nano /etc/nginx/sites-available/YOURNAME
```

### 2. Add server configuration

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

### 3. Enable the site

```bash
sudo ln -s /etc/nginx/sites-available/YOURNAME /etc/nginx/sites-enabled/YOURNAME
```

### 4. Test configuration

```bash
sudo nginx -t
```

Expected output:
- `syntax is ok`
- `test is successful`

### 5. Reload Nginx

```bash
sudo systemctl reload nginx
```

### 6. Test website

Open: `https://192.168.0.101:1111`

### Nginx commands

| Task | Command |
|---|---|
| Available sites | `ls -la /etc/nginx/sites-available/` |
| Enabled sites | `ls -la /etc/nginx/sites-enabled/` |
| Loaded configuration | `sudo nginx -T` |
| Service status | `sudo systemctl status nginx` |
| Listening ports | `sudo ss -ltnp \| grep nginx` |
| Disable site | `sudo rm /etc/nginx/sites-enabled/YOURNAME` |
| Apply changes | `sudo nginx -t && sudo systemctl reload nginx` |

To completely remove a site, also delete its configuration from `sites-available`.
