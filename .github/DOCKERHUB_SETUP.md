# GitHub Actions Setup for S3 Image

This guide explains how to set up the GitHub Actions workflow to automatically build and push the LibreStack S3-only Docker image to DockerHub.

## Required GitHub Secrets

You need to configure the following secrets in your GitHub repository:

### DockerHub Credentials

1. Go to your GitHub repository
2. Navigate to **Settings** → **Secrets and variables** → **Actions**
3. Click **New repository secret**
4. Add the following secrets:

#### DOCKERHUB_USERNAME
- **Name:** `DOCKERHUB_USERNAME`
- **Value:** Your DockerHub username

#### DOCKERHUB_PASSWORD
- **Name:** `DOCKERHUB_PASSWORD`
- **Value:** Your DockerHub access token or password

**To create a DockerHub access token:**
1. Log in to [Docker Hub](https://hub.docker.com/)
2. Click on your username → **Account Settings**
3. Go to **Security** → **Access Tokens**
4. Click **New Access Token**
5. Give it a description (e.g., "GitHub Actions")
6. Set permissions to **Read & Write**
7. Click **Generate**
8. Copy the token and use it as `DOCKERHUB_PASSWORD`

## Workflow Triggers

The workflow (`build-push-s3-image.yml`) is triggered on:

- **Push to main branch** - Builds and pushes with `latest` tag
- **Git tags** (v*.*.*) - Builds and pushes with version tags
- **Manual dispatch** - Can be triggered manually from GitHub Actions tab
- **File changes** - Only runs when relevant files are modified

## What the Workflow Does

1. **Checks out the code** with full git history (for version detection)
2. **Detects the version** using setuptools_scm
3. **Sets up Docker Buildx** for multi-platform builds
4. **Logs in to DockerHub** using your secrets
5. **Builds the image** for both:
   - `linux/amd64` (Intel/AMD processors)
   - `linux/arm64` (ARM processors like Apple Silicon, AWS Graviton)
6. **Pushes to DockerHub** with appropriate tags:
   - `latest` (on main branch)
   - Version tags (e.g., `1.2.3`, `1.2`, `1`)
   - Branch names (e.g., `main`)

## Image Tags

The workflow creates the following tags:

- `librestack/librestack-s3:latest` - Latest build from main branch
- `librestack/librestack-s3:main` - Latest build from main branch
- `librestack/librestack-s3:1.2.3` - Specific version (when tagged)
- `librestack/librestack-s3:1.2` - Minor version (when tagged)
- `librestack/librestack-s3:1` - Major version (when tagged)

## Manual Triggering

To manually trigger a build:

1. Go to your GitHub repository
2. Click **Actions** tab
3. Select **Build and Push S3 Image** workflow
4. Click **Run workflow**
5. Select the branch to build from
6. Click **Run workflow**

## Testing Locally

Before pushing, you can test the build locally:

```bash
# Build for your local platform
./build-s3.sh

# Or build multi-platform (requires Docker Buildx)
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t librestack/librestack-s3:test \
  -f Dockerfile.s3 \
  .
```

## Monitoring Builds

You can monitor the build progress:

1. Go to **Actions** tab in your repository
2. Click on the running workflow
3. View real-time logs for each step

## Troubleshooting

### Build fails with "authentication required"

- Verify your DockerHub credentials are correct
- Check that `DOCKERHUB_PASSWORD` is a valid access token
- Ensure the token has **Read & Write** permissions

### Build fails with "no space left on device"

- GitHub Actions runners have limited disk space
- The workflow uses Docker layer caching to minimize space usage
- If the issue persists, consider optimizing the Dockerfile

### Wrong version number

- Ensure your repository has git tags
- Check that setuptools_scm can detect the version
- The workflow uses `fetch-depth: 0` to get full git history

### Multi-platform build fails

- QEMU and Docker Buildx are set up automatically
- Check the workflow logs for specific platform errors
- Some dependencies might not support all platforms

## Next Steps

After setting up the secrets:

1. Push a change to trigger the workflow
2. Watch the build in the Actions tab
3. Once complete, verify the image on DockerHub:
   ```bash
   docker pull librestack/librestack-s3:latest
   docker run -p 4566:4566 librestack/librestack-s3:latest
   ```

## Workflow File Location

The workflow is defined in:
- `.github/workflows/build-push-s3-image.yml`

To modify the workflow behavior, edit this file and commit the changes.
