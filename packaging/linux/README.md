# Linux packaging

Build the official Kitty staging tree in a clean Ubuntu 26.04 container, then
wrap it in a Debian package. Do not use a hand-written launcher wrapper.

## Build dependencies

Use Chinese mirrors in the container when building in China:

- apt: `http://mirrors.tuna.tsinghua.edu.cn/ubuntu/`
- Go: `GOPROXY=https://goproxy.cn,direct`
- pip: `https://pypi.tuna.tsinghua.edu.cn/simple`

Build with system libraries and no `DEVELOP_ROOT`:

```sh
unset DEVELOP_ROOT
python3 setup.py build
python3 setup.py linux-package --prefix linux-package
```

Copy the bundled slang compiler into the staging tree before packaging:

```sh
mkdir -p linux-package/lib/kitty/bin linux-package/lib/kitty/lib
cp /path/to/slangc linux-package/lib/kitty/bin/slangc
cp -a /path/to/libslang-* linux-package/lib/kitty/lib/
```

Build the `.deb`:

```sh
./packaging/linux/build-deb.sh linux-package dist
```

The script computes runtime dependencies with `dpkg-shlibdeps` and packages
the staged files under `/usr`.
