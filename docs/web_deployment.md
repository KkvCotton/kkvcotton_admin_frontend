# Web Deployment Guide – KKV Cotton Customer Storefront

## 1. Overview

The KKV Cotton web application provides a responsive e-commerce storefront rendered directly in modern browsers via Flutter Web. It is optimized for zero-flicker loading, SEO-friendly routing via HTML5 path URL strategy, and fast graphics rendering.

---

## 2. Web Renderer Configuration

Flutter Web offers two primary renderers:
1. **CanvasKit** (`--web-renderer canvaskit`): Delivers high-fidelity graphics, custom font rendering, and pixel-perfect animations. Recommended for desktop and tablet users.
2. **HTML** (`--web-renderer html`): Smaller initial download bundle, fastest initial load time on low-bandwidth mobile devices.
3. **Auto** (`--web-renderer auto` - default): Automatically picks HTML on mobile browsers and CanvasKit on desktop browsers.

### Production Build Command

```bash
flutter build web \
  --release \
  --web-renderer auto \
  --base-href "/" \
  --dart-define=API_BASE_URL=https://kkvcotton-admin-backend.onrender.com/api/v1
```

The output artifacts are compiled into `build/web/`.

---

## 3. Web Server & Reverse Proxy Configuration (Nginx)

For single-page applications (SPA) using HTML5 path routing with `GoRouter` (`/products`, `/categories`, `/cart`, etc.), Nginx must redirect non-file requests to `index.html`:

```nginx
server {
    listen 80;
    server_name kkvcotton.com www.kkvcotton.com;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl http2;
    server_name kkvcotton.com www.kkvcotton.com;

    ssl_certificate /etc/letsencrypt/live/kkvcotton.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/kkvcotton.com/privkey.pem;

    root /var/www/kkvcotton_web;
    index index.html;

    # Gzip Compression
    gzip on;
    gzip_types text/plain text/css application/json application/javascript text/xml application/xml application/xml+rss text/javascript image/svg+xml;

    # Caching for immutable static assets
    location ~* \.(?:ico|css|js|gif|jpe?g|png|woff2?|eot|ttf|svg)$ {
        expires 6M;
        access_log off;
        add_header Cache-Control "public, max-age=15552000, immutable";
    }

    # API Gateway Reverse Proxy
    location /api/v1/ {
        proxy_pass http://127.0.0.1:8080/api/v1/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # Fallback to index.html for GoRouter
    location / {
        try_files $uri $uri/ /index.html;
    }
}
```

---

## 4. Performance & Caching Best Practices

1. **Preload Key Fonts**: Google Fonts for `Inter` and `Manrope` should be pre-cached or linked in `web/index.html` to eliminate font-swap flashing.
2. **Service Worker**: Utilize Flutter's built-in `flutter_service_worker.js` for offline asset caching.
3. **Image Optimization**: Product images served from CDN with WebP/AVIF compression.
