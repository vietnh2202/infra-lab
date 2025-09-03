#!/bin/bash
set -e

VERSION=$1

if [ -z "$VERSION" ]; then
    echo "Usage: ./tag-version.sh v1.0.0"
    exit 1
fi

echo "🏷️  Creating version tag: $VERSION"

# Add all changes
git add .

# Commit changes
git commit -m "Release $VERSION" || echo "No changes to commit"

# Create and push tag
git tag -a "$VERSION" -m "Release $VERSION"
git push origin main
git push origin "$VERSION"

echo "✅ Version $VERSION tagged and pushed"
echo ""
echo "Update production to use this version:"
echo "  source = \"git::https://github.com/YOUR_USERNAME/infra-lab.git//modules/latency-lab?ref=$VERSION\""