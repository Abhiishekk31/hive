# Docker Setup Guide for Hive

Complete guide to building and running the Hive Agent Framework using Docker.

## Quick Start

### Build and Run

```bash
# Build the Docker image
docker build -t hive:latest .

# Run a container
docker run -it --env-file .env hive:latest
```

Or use Docker Compose:

```bash
# Start the service
docker-compose up -d

# Stop the service
docker-compose down
```

## Available Dockerfiles

### 1. `Dockerfile` - Production

**Use for:** Production deployments, CI/CD pipelines, containerized agent services.

**Features:**
- Minimal base image (Python 3.11-slim)
- Optimized for size and performance
- Non-root user for security
- Health checks included
- Volume mounts for workspace persistence

**Build:**
```bash
docker build -t hive:prod .
```

### 2. `Dockerfile.dev` - Development

**Use for:** Local development, debugging, testing, exploration.

**Features:**
- Includes development tools (vim, nano, htop, etc.)
- Development dependencies (ruff, mypy, pytest, ipython, jupyter)
- Interactive bash shell
- Code mounting support
- Jupyter notebook support (port 8888)

**Build:**
```bash
docker build -f Dockerfile.dev -t hive:dev .
```

## Running Agents in Docker

### Option 1: Run Specific Agent

```bash
docker run \
  --env-file .env \
  -v $(pwd)/exports:/app/exports \
  hive:latest \
  bash -c "PYTHONPATH=/app/core:/app/exports python -m your_agent_name run --input '{...}'"
```

### Option 2: Run MCP Server

```bash
docker run \
  --env-file .env \
  -p 4001:4001 \
  hive:latest \
  python /app/tools/mcp_server.py
```

### Option 3: Interactive Development

```bash
docker run -it \
  --env-file .env \
  -v $(pwd):/app \
  hive:dev
```

## Docker Compose Configuration

### Basic Service (Default)

The `docker-compose.yml` includes:

- **Service:** `hive` - Main agent framework container
- **Volumes:** 
  - `hive_workspaces` - Persistent workspace storage
- **Ports:** 
  - `4001:4001` - MCP server (if enabled)
- **Environment:** See `.env` for API keys

### Running with Docker Compose

```bash
# Build image
docker-compose build

# Start service
docker-compose up -d

# View logs
docker-compose logs -f hive

# Stop service
docker-compose down

# Remove volumes
docker-compose down -v
```

## Environment Configuration

### Create `.env` File

```bash
# Copy the template
cp .env.example .env

# Edit with your API keys
nano .env
```

### Required Environment Variables

```bash
# LLM Configuration
ANTHROPIC_API_KEY=your_anthropic_key
# OPENAI_API_KEY=your_openai_key  # optional

# Tools Configuration
# BRAVE_SEARCH_API_KEY=your_search_api_key  # optional for web search tool
```

### Agent Runtime Configuration

```bash
# Python environment
PYTHONUNBUFFERED=1
PYTHONPATH=/app/core:/app/exports
HIVE_HOME=/app
```

## Volume Mounts

### Production Setup

```bash
docker run -v hive_workspaces:/app/workspaces hive:latest
```

**For Persistence:**
- Agent workspaces are saved in the `hive_workspaces` volume
- Accessible across container restarts

### Development Setup

```bash
docker run -it \
  -v $(pwd)/core:/app/core \
  -v $(pwd)/tools:/app/tools \
  -v $(pwd)/exports:/app/exports \
  hive:dev
```

**Benefits:**
- Code changes are reflected immediately
- No need to rebuild image
- Direct IDE support from host

## Building Custom Images

### Multi-stage Build (Production Optimized)

If you need further optimization:

```dockerfile
FROM python:3.11-slim as builder
WORKDIR /app
COPY . .
RUN pip install -e ./core
RUN pip install -e ./tools

FROM python:3.11-slim
WORKDIR /app
COPY --from=builder /app /app
COPY --from=builder /usr/local/lib/python3.11/site-packages /usr/local/lib/python3.11/site-packages
RUN useradd -m appuser
USER appuser
CMD ["python", "--version"]
```

### Custom Agents Image

Create a `Dockerfile.agent` for specific agent deployments:

```dockerfile
FROM hive:latest

# Copy your specific agent
COPY exports/your_agent /app/exports/your_agent

# Set as default command
CMD ["bash", "-c", "PYTHONPATH=/app/core:/app/exports python -m your_agent run"]
```

Build and run:
```bash
docker build -f Dockerfile.agent -t your-agent:latest .
docker run --env-file .env your-agent:latest
```

## Troubleshooting

### Image Build Issues

```bash
# Rebuild without cache
docker build --no-cache -t hive:latest .

# Check build logs
docker build -t hive:latest . 2>&1 | tee build.log
```

### Runtime Issues

```bash
# Check container logs
docker logs <container_id>

# Interactive debugging
docker run -it --entrypoint /bin/bash hive:latest

# Verify installations
docker run hive:latest python -c "import framework; import aden_tools; print('OK')"
```

### Volume Issues

```bash
# List volumes
docker volume ls

# Inspect volume
docker volume inspect hive_workspaces

# Clean up unused volumes
docker volume prune
```

## Security Best Practices

1. **Non-root User**: Both Dockerfiles create a non-root `appuser` (UID 1001)

2. **Minimal Base Image**: Uses `python:3.11-slim` to reduce attack surface

3. **API Key Management**:
   ```bash
   # Never commit .env files
   echo ".env" >> .gitignore
   
   # Use Docker secrets in production
   docker secrets create anthropic_key /path/to/key
   ```

4. **Read-only Filesystems**:
   ```bash
   docker run --read-only \
     -v /app/workspaces:/app/workspaces:rw \
     hive:latest
   ```

5. **Resource Limits**:
   ```bash
   docker run \
     --memory 2g \
     --cpus 2 \
     hive:latest
   ```

## Performance Optimization

### Layer Caching

The Dockerfiles are optimized for Docker layer caching:
1. System dependencies first
2. Copy project files
3. Install Python packages
4. User creation

Modify files in reverse order to leverage cache better.

### Build Time

```bash
# Profile build time
time docker build -t hive:latest .

# Use BuildKit for faster builds
DOCKER_BUILDKIT=1 docker build -t hive:latest .
```

## Kubernetes Deployment

Example Kubernetes manifest:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: hive-agent
spec:
  replicas: 1
  selector:
    matchLabels:
      app: hive-agent
  template:
    metadata:
      labels:
        app: hive-agent
    spec:
      containers:
      - name: hive
        image: hive:latest
        ports:
        - containerPort: 4001
        env:
        - name: ANTHROPIC_API_KEY
          valueFrom:
            secretKeyRef:
              name: hive-secrets
              key: anthropic-key
        volumeMounts:
        - name: workspaces
          mountPath: /app/workspaces
      volumes:
      - name: workspaces
        emptyDir: {}
```

Deploy:
```bash
kubectl apply -f k8s-deployment.yaml
```

## CI/CD Integration

### GitHub Actions Example

```yaml
name: Build Docker Image

on: [push]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Build image
        run: docker build -t hive:${{ github.sha }} .
      
      - name: Test image
        run: |
          docker run hive:${{ github.sha }} \
            python -c "import framework; import aden_tools; print('OK')"
      
      - name: Push to registry
        run: |
          docker tag hive:${{ github.sha }} adenhq/hive:latest
          docker push adenhq/hive:latest
```

## Support

For issues or questions:

- **Documentation**: https://docs.adenhq.com/
- **GitHub Issues**: https://github.com/adenhq/hive/issues
- **Discord**: https://discord.com/invite/MXE49hrKDk

## License

Apache 2.0 - See LICENSE file for details
