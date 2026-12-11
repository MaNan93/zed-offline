#!/bin/bash
set -euxo pipefail
dnf -y install dnf-plugins-core
dnf config-manager --set-enabled powertools
dnf -y install epel-release
dnf -y install gcc-toolset-13 gcc-toolset-13-gcc-c++ clang lld llvm-devel cmake make ninja-build pkgconf-pkg-config git curl tar gzip xz binutils alsa-lib-devel fontconfig-devel freetype-devel glib2-devel libva-devel wayland-devel libxcb-devel libX11-devel libxkbcommon-devel libxkbcommon-x11-devel openssl-devel libzstd-devel vulkan-loader sqlite-devel pipewire-devel jq perl-interpreter libgit2-devel libdrm-devel
set +u
source /opt/rh/gcc-toolset-13/enable
set -u
export CC=gcc CXX=g++
export CARGO_HOME=/cache/cargo
export RUSTUP_HOME=/cache/rustup
export PATH="$CARGO_HOME/bin:$PATH"
export CARGO_BUILD_JOBS=3
export CARGO_PROFILE_RELEASE_DEBUG=0
export CARGO_PROFILE_RELEASE_LTO=false
export CARGO_NET_GIT_FETCH_WITH_CLI=true
mkdir -p /cache /src/dist
curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain none
cd /tmp
tag="${ZED_REF:-}"
if [[ -z "$tag" ]]; then
  tag=$(git ls-remote --tags --refs https://github.com/zed-industries/zed.git 'refs/tags/v*' | awk '{sub("refs/tags/","",$2); print $2}' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+
fi
git clone --depth 1 --branch "$tag" https://github.com/zed-industries/zed.git zed
cd zed
git rev-parse HEAD
rustup show
rustc --version
cargo build --locked --release -p zed -p cli
out=/tmp/zed-rocky8.10-x86_64
mkdir -p "$out"/{bin,libexec,lib,share}
install -m755 target/release/zed "$out/libexec/zed-editor"
install -m755 target/release/cli "$out/bin/zed"
for f in "$out/bin/zed" "$out/libexec/zed-editor"; do
  ldd "$f"
  while read -r name path; do
    case "$name" in libc.so.*|libm.so.*|libpthread.so.*|libdl.so.*|librt.so.*|libresolv.so.*|ld-linux*|libnss_*|libvulkan.so.*|libGL*|libEGL*) continue;; esac
    if [[ -f "$path" && ! -e "$out/lib/$name" ]]; then cp -L "$path" "$out/lib/$name"; fi
  done < <(ldd "$f" | awk '$2 == "=>" && $3 ~ /^\// {print $1,$3}')
done
for f in "$out"/bin/* "$out"/libexec/* "$out"/lib/*; do
  readelf --version-info "$f" | awk '/Name: GLIBC_[0-9]/ {for(i=1;i<=NF;i++) if($i ~ /^GLIBC_[0-9]/) print $i}' > /tmp/abi
  if sort -Vu /tmp/abi | grep -E '^GLIBC_(2\.(29|[3-9][0-9]|[0-9]{3,})|[3-9]\.)'; then echo "Incompatible ABI: $f"; exit 1; fi
  LD_LIBRARY_PATH="$out/lib" ldd -r "$f" > /tmp/ldd-log 2>&1
  if grep -E 'not found|undefined symbol' /tmp/ldd-log; then exit 1; fi
done
printf '%s\n' "$tag" > "$out/VERSION"
git rev-parse HEAD >> "$out/VERSION"
cat > "$out/run.sh" <<'SH'
#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
unset LD_PRELOAD
export LD_LIBRARY_PATH="$root/lib"
export ZED_ALLOW_EMULATED_GPU=1
exec "$root/bin/zed" "$@"
SH
chmod +x "$out/run.sh"
LD_LIBRARY_PATH="$out/lib" "$out/bin/zed" --version
tar -C /tmp -czf /src/dist/zed-rocky8.10-x86_64.tar.gz "$(basename "$out")"
 | sort -V | tail -n1)
  test -n "$tag"
fi
git clone --depth 1 --branch "$tag" https://github.com/zed-industries/zed.git zed
cd zed
git rev-parse HEAD
rustup show
rustc --version
cargo build --locked --release -p zed -p cli
out=/tmp/zed-rocky8.10-x86_64
mkdir -p "$out"/{bin,libexec,lib,share}
install -m755 target/release/zed "$out/libexec/zed-editor"
install -m755 target/release/cli "$out/bin/zed"
for f in "$out/bin/zed" "$out/libexec/zed-editor"; do
  ldd "$f"
  while read -r name path; do
    case "$name" in libc.so.*|libm.so.*|libpthread.so.*|libdl.so.*|librt.so.*|libresolv.so.*|ld-linux*|libnss_*|libvulkan.so.*|libGL*|libEGL*) continue;; esac
    if [[ -f "$path" && ! -e "$out/lib/$name" ]]; then cp -L "$path" "$out/lib/$name"; fi
  done < <(ldd "$f" | awk '$2 == "=>" && $3 ~ /^\// {print $1,$3}')
done
for f in "$out"/bin/* "$out"/libexec/* "$out"/lib/*; do
  readelf --version-info "$f" | awk '/Name: GLIBC_[0-9]/ {for(i=1;i<=NF;i++) if($i ~ /^GLIBC_[0-9]/) print $i}' > /tmp/abi
  if sort -Vu /tmp/abi | grep -E '^GLIBC_(2\.(29|[3-9][0-9]|[0-9]{3,})|[3-9]\.)'; then echo "Incompatible ABI: $f"; exit 1; fi
  LD_LIBRARY_PATH="$out/lib" ldd -r "$f" > /tmp/ldd-log 2>&1
  if grep -E 'not found|undefined symbol' /tmp/ldd-log; then exit 1; fi
done
printf '%s\n' "$tag" > "$out/VERSION"
git rev-parse HEAD >> "$out/VERSION"
cat > "$out/run.sh" <<'SH'
#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
unset LD_PRELOAD
export LD_LIBRARY_PATH="$root/lib"
export ZED_ALLOW_EMULATED_GPU=1
exec "$root/bin/zed" "$@"
SH
chmod +x "$out/run.sh"
LD_LIBRARY_PATH="$out/lib" "$out/bin/zed" --version
tar -C /tmp -czf /src/dist/zed-rocky8.10-x86_64.tar.gz "$(basename "$out")"
