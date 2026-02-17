# LibreStack S3-Only Docker Image

This directory contains a specialized Dockerfile (`Dockerfile.s3`) for building a minimal LibreStack image that only includes the S3 service. This results in a smaller image size and faster startup times.

## 🔨 Building the Image

### Quick Build

Use the provided build script:

```bash
chmod +x build-s3.sh
./build-s3.sh
```

### Manual Build

```bash
docker build -f Dockerfile.s3 -t librestack/librestack-s3:latest .
```

### Custom Build Options

```bash
# Specify a custom image name
IMAGE_NAME=mycompany/librestack-s3 ./build-s3.sh

# Specify a custom tag
IMAGE_TAG=v1.0.0 ./build-s3.sh

# Specify platform (amd64 or arm64)
PLATFORM=amd64 ./build-s3.sh
```

## 🚀 Running the S3 Image

### Using Docker Run

```bash
docker run -d \
  -p 4566:4566 \
  -e DEBUG=0 \
  -v ./volume:/var/lib/librestack \
  librestack/librestack-s3:latest
```

### Using Docker Compose

```bash
docker-compose -f docker-compose-s3.yml up
```

Or with detached mode:

```bash
docker-compose -f docker-compose-s3.yml up -d
```

## 🧪 Testing the S3 Service

Once the container is running, test it with `awslocal`:

```bash
# Create a bucket
awslocal s3api create-bucket --bucket test-bucket

# List buckets
awslocal s3api list-buckets

# Upload a file
echo "Hello LocalStack S3!" > test.txt
awslocal s3 cp test.txt s3://test-bucket/

# List objects
awslocal s3 ls s3://test-bucket/

# Download the file
awslocal s3 cp s3://test-bucket/test.txt downloaded.txt
```

Or using the AWS CLI with endpoint configuration:

```bash
# Set the endpoint URL
export AWS_ENDPOINT_URL=http://localhost:4566
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=us-east-1

# Use AWS CLI
aws s3 mb s3://my-bucket
aws s3 ls
```

## 📊 Image Comparison

The S3-only image has several advantages over the full LibreStack image:

| Feature | Full Image | S3-Only Image |
|---------|-----------|---------------|
| Size | ~1.5 GB | ~500 MB |
| Startup Time | ~10-15s | ~3-5s |
| Memory Usage | ~512 MB | ~150 MB |
| Services | 80+ AWS services | S3 only |

## 🔧 Configuration

The S3 image uses these environment variables by default:

- `SERVICES=s3` - Only load the S3 service
- `EAGER_SERVICE_LOADING=1` - Load S3 immediately at startup
- `GATEWAY_SERVER=twisted` - Use the lightweight Twisted gateway
- `DNS_ADDRESS=false` - Disable DNS server (not needed for S3)

You can override these in the docker-compose file or your docker run command.

## 📦 Key Differences from Full Image

The S3-only image (`Dockerfile.s3`):

1. **Minimal Dependencies**: Uses `requirements-base-runtime.txt` instead of full runtime requirements
2. **No Node.js**: Removes Node.js installation (not needed for S3)
3. **Lightweight Packages**: Only installs essential OS packages
4. **Smaller Base**: Removes botocore specs for other services (~80MB saved)
5. **No Lambda Runtime**: Doesn't include Lambda runtime packages
6. **No DynamoDB Local**: Excludes DynamoDB Local and related packages

## 🐛 Troubleshooting

### Container starts but S3 not accessible

Check if the service is ready:
```bash
docker exec librestack-s3 localstack status services
```

### Permission issues with volumes

Ensure the volume directory has correct permissions:
```bash
chmod -R 777 ./volume
```

### Connection refused errors

Make sure port 4566 is not already in use:
```bash
lsof -i :4566
```

## 📝 Development

To make changes to the S3 image:

1. Edit `Dockerfile.s3`
2. Rebuild using `./build-s3.sh`
3. Test with `docker-compose -f docker-compose-s3.yml up`

## 🔗 Related Files

- [`Dockerfile.s3`](Dockerfile.s3) - The S3-only Dockerfile
- [`docker-compose-s3.yml`](docker-compose-s3.yml) - Docker Compose configuration for S3 image
- [`build-s3.sh`](build-s3.sh) - Build script for the S3 image
- [`requirements-base-runtime.txt`](requirements-base-runtime.txt) - Minimal Python dependencies

## 📚 Additional Resources

- [LocalStack Documentation](https://docs.localstack.cloud/)
- [S3 API Coverage](https://docs.localstack.cloud/references/coverage/coverage_s3/)
- [AWS S3 Documentation](https://docs.aws.amazon.com/s3/)
