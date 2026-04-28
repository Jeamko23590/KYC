# Deployment Guide

## Docker Deployment

### Quick Start with Docker

1. Build the Docker image:
```bash
docker build -t face-recognition-api .
```

2. Run the container:
```bash
docker run -d \
  -p 8080:8080 \
  -v $(pwd)/config:/app/config \
  -v $(pwd)/data:/app/data \
  --name face-recognition-api \
  face-recognition-api
```

3. Check logs:
```bash
docker logs -f face-recognition-api
```

### Using Docker Compose

1. Start the service:
```bash
docker-compose up -d
```

2. View logs:
```bash
docker-compose logs -f
```

3. Stop the service:
```bash
docker-compose down
```

## Production Deployment

### Environment Variables

Create a `.env` file:

```bash
PORT=8080
API_KEYS_PATH=/app/config/api_keys.json
STUDENT_DB_PATH=/app/data/students.json
LOG_LEVEL=info
MAX_IMAGE_SIZE=2097152
FACE_MATCH_THRESHOLD=0.60
```

### Nginx Reverse Proxy

Configure Nginx as a reverse proxy:

```nginx
server {
    listen 80;
    server_name your-domain.com;

    # Redirect to HTTPS
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name your-domain.com;

    ssl_certificate /path/to/cert.pem;
    ssl_certificate_key /path/to/key.pem;

    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;

    # Rate limiting
    limit_req_zone $binary_remote_addr zone=api_limit:10m rate=10r/s;
    limit_req zone=api_limit burst=20 nodelay;

    # Max body size for image uploads
    client_max_body_size 5M;

    location / {
        proxy_pass http://localhost:8080;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
        
        # Timeouts
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
    }
}
```

### Systemd Service

Create `/etc/systemd/system/face-recognition-api.service`:

```ini
[Unit]
Description=Face Recognition API
After=network.target

[Service]
Type=simple
User=www-data
WorkingDirectory=/opt/face-recognition-api
ExecStart=/usr/bin/dart run bin/server.dart
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal

Environment="PORT=8080"
Environment="API_KEYS_PATH=/opt/face-recognition-api/config/api_keys.json"
Environment="STUDENT_DB_PATH=/opt/face-recognition-api/data/students.json"

[Install]
WantedBy=multi-user.target
```

Enable and start:
```bash
sudo systemctl enable face-recognition-api
sudo systemctl start face-recognition-api
sudo systemctl status face-recognition-api
```

## Cloud Deployment

### AWS EC2

1. Launch EC2 instance (t3.medium or larger recommended)
2. Install Docker:
```bash
sudo yum update -y
sudo yum install docker -y
sudo service docker start
sudo usermod -a -G docker ec2-user
```

3. Deploy using Docker Compose
4. Configure security group to allow port 8080
5. Set up Elastic IP for static address

### Google Cloud Run

1. Build and push to Container Registry:
```bash
gcloud builds submit --tag gcr.io/PROJECT_ID/face-recognition-api
```

2. Deploy to Cloud Run:
```bash
gcloud run deploy face-recognition-api \
  --image gcr.io/PROJECT_ID/face-recognition-api \
  --platform managed \
  --region us-central1 \
  --allow-unauthenticated \
  --memory 2Gi \
  --timeout 60s
```

### Azure Container Instances

```bash
az container create \
  --resource-group myResourceGroup \
  --name face-recognition-api \
  --image face-recognition-api:latest \
  --dns-name-label face-api \
  --ports 8080 \
  --memory 2 \
  --cpu 2
```

## Monitoring

### Health Checks

Monitor the `/health` endpoint:

```bash
#!/bin/bash
# health-check.sh

HEALTH_URL="http://localhost:8080/health"
RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" $HEALTH_URL)

if [ $RESPONSE -eq 200 ]; then
    echo "✅ API is healthy"
    exit 0
else
    echo "❌ API is down (HTTP $RESPONSE)"
    exit 1
fi
```

### Logging

View logs:
```bash
# Docker
docker logs -f face-recognition-api

# Systemd
journalctl -u face-recognition-api -f

# Docker Compose
docker-compose logs -f
```

### Metrics

Track key metrics:
- Request rate
- Response time
- Error rate
- API key usage
- Face match success rate

## Backup

### Database Backup

```bash
#!/bin/bash
# backup.sh

BACKUP_DIR="/backups"
DATE=$(date +%Y%m%d_%H%M%S)

# Backup student database
cp data/students.json "$BACKUP_DIR/students_$DATE.json"

# Backup API keys
cp config/api_keys.json "$BACKUP_DIR/api_keys_$DATE.json"

# Keep only last 30 days
find $BACKUP_DIR -name "*.json" -mtime +30 -delete

echo "✅ Backup completed: $DATE"
```

Schedule with cron:
```bash
0 2 * * * /opt/face-recognition-api/backup.sh
```

## Scaling

### Horizontal Scaling

Use a load balancer with multiple instances:

```yaml
# docker-compose-scaled.yml
version: '3.8'

services:
  face-recognition-api:
    build: .
    environment:
      - PORT=8080
    volumes:
      - ./config:/app/config
      - ./data:/app/data
    deploy:
      replicas: 3
      
  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf
    depends_on:
      - face-recognition-api
```

### Database Scaling

For high-volume deployments, consider:
- PostgreSQL for student database
- Redis for caching
- S3 for face embeddings storage

## Security Hardening

1. Use HTTPS only
2. Implement rate limiting
3. Enable API key rotation
4. Set up IP whitelisting
5. Use secrets management (AWS Secrets Manager, HashiCorp Vault)
6. Regular security updates
7. Audit logging

## Troubleshooting

### High Memory Usage

Increase container memory:
```bash
docker run -m 4g face-recognition-api
```

### Slow Response Times

- Reduce image sizes before upload
- Enable caching
- Scale horizontally
- Optimize face detection settings

### Connection Timeouts

Increase timeouts in Nginx and application:
```nginx
proxy_read_timeout 120s;
```

## Support

For deployment issues:
- Check logs first
- Verify environment variables
- Test health endpoint
- Review resource usage
