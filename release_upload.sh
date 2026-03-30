#!/bin/bash
set -euo pipefail

REPO_NAME="$(basename "$PWD")"
VERSION="v0.1.0"
TITLE="$VERSION"
NOTES="Input files release"

echo "Repository: $REPO_NAME"
echo "Release tag: $VERSION"

if ! command -v gh >/dev/null 2>&1; then
  echo "Error: gh CLI is not installed."
  echo "Install it first."
  exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
  echo "Error: GitHub CLI is not authenticated."
  echo "Run: gh auth login"
  exit 1
fi

if [ ! -d "input" ]; then
  echo "Error: input directory not found in current directory."
  exit 1
fi

FILES=()
for f in input/*; do
  if [ -f "$f" ]; then
    FILES+=("$f")
  fi
done

if [ "${#FILES[@]}" -eq 0 ]; then
  echo "Error: no files found in input/ directory."
  exit 1
fi

USERNAME="$(gh api user --jq .login)"

if ! gh repo view "$USERNAME/$REPO_NAME" >/dev/null 2>&1; then
  echo "Creating repository: $USERNAME/$REPO_NAME"
  gh repo create "$REPO_NAME" --public
else
  echo "Repository already exists: $USERNAME/$REPO_NAME"
fi

if [ ! -d ".git" ]; then
  git init
  git add .
  git commit -m "init"
  git branch -M main
  git remote add origin "https://github.com/$USERNAME/$REPO_NAME.git"
  git push -u origin main
else
  if ! git remote get-url origin >/dev/null 2>&1; then
    git remote add origin "https://github.com/$USERNAME/$REPO_NAME.git"
  fi
fi

echo "Files to upload:"
printf ' - %s\n' "${FILES[@]}"

if gh release view "$VERSION" --repo "$USERNAME/$REPO_NAME" >/dev/null 2>&1; then
  echo "Release already exists. Uploading with overwrite..."
  gh release upload "$VERSION" "${FILES[@]}" \
    --repo "$USERNAME/$REPO_NAME" \
    --clobber
else
  echo "Creating release and uploading files..."
  gh release create "$VERSION" "${FILES[@]}" \
    --repo "$USERNAME/$REPO_NAME" \
    --title "$TITLE" \
    --notes "$NOTES"
fi

echo
echo "Done."
echo "Release page:"
echo "https://github.com/$USERNAME/$REPO_NAME/releases/tag/$VERSION"
echo
echo "Download URLs:"
for f in "${FILES[@]}"; do
  base="$(basename "$f")"
  echo "https://github.com/$USERNAME/$REPO_NAME/releases/download/$VERSION/$base"
done
