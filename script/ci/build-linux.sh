#!/usr/bin/env bash
set -euo pipefail
# UBI 8 owns the oldest supported glibc; never compile on the newer host.
case "$(uname -m)" in
  x86_64)
    rustup_sha256=dda7234360b7f578ca8b0ddcb80145646fa61a67c1720a5abc7051b35c9fcb71
    export RUSTFLAGS="-C target-cpu=x86-64"
    ;;
  aarch64)
    # The aarch64-unknown-linux-gnu default (generic ARMv8-A) is the baseline.
    rustup_sha256=15f6e4ce9f583b929c996c91562bad6d4454f3281de858b02cdfdef615fac433
    ;;
  *) echo "Unsupported Linux architecture $(uname -m)" >&2; exit 1 ;;
esac
ldd --version
export CARGO_HOME=/tmp/forme-cargo
export RUSTUP_HOME=/tmp/forme-rustup
curl -4 --fail --silent --show-error -o /tmp/rustup-init \
  "https://static.rust-lang.org/rustup/archive/1.29.1/$(uname -m)-unknown-linux-gnu/rustup-init"
echo "$rustup_sha256  /tmp/rustup-init" | sha256sum -c -
chmod +x /tmp/rustup-init
/tmp/rustup-init -y --no-modify-path --profile minimal --default-toolchain 1.94.0
export PATH="$CARGO_HOME/bin:$PATH"
gem install bundler --version 4.0.24 --no-document
export BUNDLE_WITHOUT=rails
bundle _4.0.24_ install
bundle _4.0.24_ exec rake compile
cargo test --release --locked --manifest-path ext/forme_pdf/Cargo.toml
bundle _4.0.24_ exec rspec --exclude-pattern spec/rails_spec.rb
ruby script/ci/check-linux-abi.rb
ruby script/notices.rb
bundle _4.0.24_ exec rake 'package[source]'
bundle _4.0.24_ exec rake 'package[native]'
ruby script/test_packages.rb
