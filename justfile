id := "st.lynx.plugins.opendeck-akp03.sdPlugin"
zigbuild_cache := env_var_or_default("XDG_CACHE_HOME", if os() == "macos" { join(env_var("HOME"), "Library", "Caches") } else { join(env_var("HOME"), ".cache") }) / "cargo-zigbuild"

release next=`git cliff --bumped-version | tr -d "v"`: (bump next) package (tag next)

release-gh next=`git cliff --bumped-version | tr -d "v"`: (bump next) (tag next)
    git push origin HEAD --tags

package: build-linux build-mac build-win collect zip

bump next=`git cliff --bumped-version | tr -d "v"`:
    git diff --cached --exit-code

    echo "We will bump version to {{next}}, press any key"
    read ans

    sed -i 's/"Version": ".*"/"Version": "{{next}}"/g' manifest.json
    sed -i 's/^version = ".*"$/version = "{{next}}"/g' Cargo.toml

tag next=`git cliff --bumped-version | tr -d "v"`:
    echo "Generating changelog"
    git cliff -o CHANGELOG.md --tag v{{next}}

    echo "We will now commit the changes, please review before pressing any key"
    read ans

    git add .
    git commit -m "chore(release): v{{next}}"
    git tag "v{{next}}"

build-linux:
    cargo build --release --target x86_64-unknown-linux-gnu --target-dir target/plugin-linux

build-mac:
    mkdir -p "{{zigbuild_cache}}"
    docker run --rm -it \
        --user "$(id -u):$(id -g)" \
        -e HOME=/cache \
        -e CARGO_HOME=/cache/cargo \
        -e RUSTUP_HOME=/usr/local/rustup \
        -v "$(pwd):/io" \
        -v "{{zigbuild_cache}}:/cache" \
        -w /io \
        ghcr.io/rust-cross/cargo-zigbuild:latest \
        cargo zigbuild --release --target universal2-apple-darwin --target-dir target/plugin-mac

build-win:
    cargo build --release --target x86_64-pc-windows-gnu --target-dir target/plugin-win

clean:
    sudo rm -rf target/

collect:
    rm -rf build
    mkdir -p build/{{id}}
    cp -r assets build/{{id}}
    cp manifest.json build/{{id}}
    cp target/plugin-linux/x86_64-unknown-linux-gnu/release/opendeck-akp03 build/{{id}}/opendeck-akp03-linux
    cp target/plugin-mac/universal2-apple-darwin/release/opendeck-akp03 build/{{id}}/opendeck-akp03-mac
    cp target/plugin-win/x86_64-pc-windows-gnu/release/opendeck-akp03.exe build/{{id}}/opendeck-akp03-win.exe

[working-directory: "build"]
zip:
    zip -r opendeck-akp03.plugin.zip {{id}}/
