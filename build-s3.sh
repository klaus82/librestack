#!/usr/bin/env bash

set -eo pipefail

# Build script for LibreStack S3-only Docker image

IMAGE_NAME=${IMAGE_NAME:-"librestack/librestack-s3"}
IMAGE_TAG=${IMAGE_TAG:-"latest"}
PLATFORM=${PLATFORM:-$(uname -m | sed 's/x86_64/amd64/' | sed 's/aarch64/arm64/')}

echo "Building LibreStack S3-only Docker image..."
echo "Image: $IMAGE_NAME:$IMAGE_TAG"
echo "Platform: $PLATFORM"
echo ""

# Get version from setuptools_scm if available
if command -v python3 &> /dev/null && python3 -c "import setuptools_scm" 2>/dev/null; then
  BUILD_VERSION=$(python3 -m setuptools_scm)
else
  BUILD_VERSION="0.0.1"
fi

echo "Build version: $BUILD_VERSION"
echo ""

# Build the image
DOCKER_BUILDKIT=1 docker build \
  --platform linux/$PLATFORM \
  --build-arg LIBRESTACK_BUILD_VERSION=$BUILD_VERSION \
  --build-arg LIBRESTACK_BUILD_GIT_HASH=$(git rev-parse --short HEAD 2>/dev/null || echo "unknown") \
  --build-arg LIBRESTACK_BUILD_DATE=$(date -u +"%Y-%m-%d") \
  -t "$IMAGE_NAME:$IMAGE_TAG" \
  -f Dockerfile.s3 \
  .

echo ""
echo "✅ Build complete!"
echo "   Image: $IMAGE_NAME:$IMAGE_TAG"
echo ""
echo "To run the S3-only container:"
echo "  docker run -d -p 4566:4566 $IMAGE_NAME:$IMAGE_TAG"
echo ""
echo "Or using docker-compose:"
echo "  docker-compose -f docker-compose-s3.yml up"
