#!/bin/bash
set -euxo pipefail
dnf -y install dnf-plugins-core
dnf config-manager --set-enabled powertools
dnf -y install gcc-toolset-13 gcc-toolset-13-gcc-c++ python3.11 python3.11-pip curl tar xz binutils pkgconf-pkg-config bison flex cmake make libdrm-devel libX11-devel libxcb-devel libXrandr-devel libXext-devel libXfixes-devel libxshmfence-devel xorg-x11-server-Xvfb vulkan-tools vulkan-loader vulkan-headers zlib-devel libzstd-devel expat-devel elfutils-libelf-devel systemd-devel
set +u
source /opt/rh/gcc-toolset-13/enable
set -u
python3.11 -m venv /opt/mesa-venv
source /opt/mesa-venv/bin/activate
python -m pip install meson==1.5.2 ninja mako pyyaml packaging
python3 -c 'import mako; print(mako.__version__)'
# Pin LLVM to a version contemporary with Mesa 24.2 rather than the rolling distro LLVM.
if [[ ! -x /opt/llvm17/bin/llvm-config ]]; then
mkdir -p /tmp/llvm-src
curl -fL --retry 3 https://github.com/llvm/llvm-project/releases/download/llvmorg-17.0.6/llvm-project-17.0.6.src.tar.xz -o /tmp/llvm-src/llvm.tar.xz
tar -C /tmp/llvm-src -xf /tmp/llvm-src/llvm.tar.xz
cmake -S /tmp/llvm-src/llvm-project-17.0.6.src/llvm -B /tmp/llvm-build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/opt/llvm17 -DLLVM_TARGETS_TO_BUILD=X86 -DLLVM_BUILD_LLVM_DYLIB=ON -DLLVM_LINK_LLVM_DYLIB=ON -DLLVM_INCLUDE_TESTS=OFF -DLLVM_INCLUDE_EXAMPLES=OFF -DLLVM_INCLUDE_BENCHMARKS=OFF -DLLVM_ENABLE_TERMINFO=OFF
cmake --build /tmp/llvm-build -j 3
cmake --install /tmp/llvm-build
fi
export PATH=/opt/llvm17/bin:$PATH
export LD_LIBRARY_PATH=/opt/llvm17/lib:${LD_LIBRARY_PATH:-}
llvm-config --version
work=$(mktemp -d)
out=/tmp/vulkan-rocky8.10-x86_64
mkdir -p "$out"/{bin,lib}
cd "$work"
curl -fL --retry 3 https://archive.mesa3d.org/mesa-24.2.8.tar.xz -o mesa.tar.xz
tar xf mesa.tar.xz
cd mesa-24.2.8
meson setup build --prefix=/usr --libdir=lib64 -Dbuildtype=release -Dcpp_rtti=false -Dplatforms=x11 -Dgallium-drivers=llvmpipe -Dvulkan-drivers=swrast -Dllvm=enabled -Dshared-llvm=enabled -Dglx=disabled -Degl=disabled -Dgbm=disabled -Dopengl=false -Dgles1=disabled -Dgles2=disabled -Dvideo-codecs= -Dvalgrind=disabled -Dlibunwind=disabled
meson compile -C build -j 3
DESTDIR="$work/stage" meson install -C build
cp "$work/stage/usr/lib64/libvulkan_lvp.so" "$out/lib/"
cp -L /usr/lib64/libvulkan.so.1 "$out/lib/"
cp /usr/bin/vulkaninfo /usr/bin/vkcube "$out/bin/"
for f in "$out"/lib/*.so* "$out"/bin/*; do
  ldd "$f"
  while read -r name path; do
    case "$name" in libc.so.*|libm.so.*|libpthread.so.*|libdl.so.*|librt.so.*|libresolv.so.*|ld-linux*|libnss_*) continue;; esac
    if [[ -f "$path" ]]; then if [[ ! -e "$out/lib/$name" ]]; then cp -L "$path" "$out/lib/$name"; fi; fi
  done < <(ldd "$f" | awk '$2 == "=>" && $3 ~ /^\// {print $1,$3}')
done
cp /src/run.sh /src/README.md "$out/"
chmod +x "$out/run.sh"
for f in "$out"/bin/* "$out"/lib/*; do
  readelf --version-info "$f" > "$work/versions"
  python3.11 -c 'import re,sys; s=open(sys.argv[1]).read(); v=[tuple(map(int,x.split("."))) for x in re.findall(r"Name: GLIBC_([0-9.]+)",s)]; assert all(x <= (2,28) for x in v), (sys.argv[2],v)' "$work/versions" "$f"
  LD_LIBRARY_PATH="$out/lib" ldd -r "$f" > "$work/ldd" 2>&1
  if grep -E 'not found|undefined symbol' "$work/ldd"; then exit 1; fi
done
Xvfb :99 -screen 0 1280x800x24 -nolisten tcp &
xp=$!
trap 'kill "$xp" || true' EXIT
sleep 3
export DISPLAY=:99
bash "$out/run.sh" info | tee "$work/info"
grep -E 'apiVersion.*1\.[3-9]' "$work/info"
bash "$out/run.sh" cube --c 60
mkdir -p /src/dist
tar -C /tmp -czf /src/dist/vulkan-rocky8.10-x86_64.tar.gz "$(basename "$out")"
