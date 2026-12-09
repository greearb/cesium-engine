# cesium-engine

> **Native C CoreDevice Protocol Daemon for WDA-Free iOS Automation & Device Farm Infrastructure**

`cesium-engine` is a native C daemon (~179 KB compiled) that connects directly to Apple's native **CoreDevice** daemons on physical iPhones and iPads running iOS 17+ over USB or Wi-Fi (`usbmuxd` and CDTunnel IPv6).

It exposes a **JSON-RPC** control socket (`localhost:9876`) and raw **H.265 / RVRA** video stream, enabling:
- **< 10ms hardware digitizer touch injection** (58-byte HID reports) and Indigo HID keystroke injection.
- **Sub-80ms full accessibility hierarchy dump** (`axAuditDaemon`).
- **Real-time 60 FPS H.265 screen streaming** (`displayservice`).
- **Instant app launch and process termination** (`appservice`).
- **Zero WebDriverAgent (WDA)**, zero Apple Developer Accounts, and zero profile resigning.

---

## Provenance & Open-Source Attribution

This repository maintains the native C CoreDevice engine component of the Cesium iOS automation platform.

- **Upstream Origin:** The underlying CoreDevice RemoteXPC protocol framing, binary XPC serialization, host daemon, and H.265 RTP depacketizer are derived from the open-source [rPlayHub](https://github.com/rPlayAI/rPlayHub) project (`core/` and `host-c/` modules).
  - Baseline commit imported from `https://github.com/rPlayAI/rPlayHub.git`: **`fe6a7a9f1cff431acfda142cd3564fc8e0e849a3`**.
  - Unmodified upstream files live at the root commit (and on the `upstream` branch), generated with `scripts/sync_rplayhub.sh`.
- **Cesium Enhancements:** All commits after the upstream baseline apply Linux enterprise networking, multi-device scaling, Indigo HID input, and stability improvements as standard Git commits on top of upstream.
- **System Boundaries & Ownership:**
  - **`cesium-engine` (This Repository):** Derived from upstream `rPlayHub` C protocol code (`core/` and `host-c/`), adapted for Linux deployment and multi-device automation.
  - **Cesium Platform ([`cesium-ios`](https://github.com/sunil1306-ps/cesium-ios)):** Original Cesium implementation containing the Go W3C WebDriver server (`provider/`), device hub & stream multiplexer (`hub/`), models (`common/`), web dashboard (`static/`), Python SDK, and test suites (`rat_scripts/`).

---

## Repository Structure

```
cesium-engine/
├── core/                        # CoreDevice wire protocol implementations
│   ├── rp_coredevice.c / .h     # Device pairing & CDTunnel tunnel management
│   ├── rp_http2.c / .h          # RFC 7540 HTTP/2 stream multiplexer
│   ├── rp_remotexpc.c / .h      # RemoteXPC framing & stream handshake
│   ├── rp_xpc.c / .h            # Apple binary XPC dictionary serializer/deserializer
│   ├── rp_media_offer.c / .h    # RVRA H.265 SDP & media negotiation
│   ├── rp_rtp.c / .h            # RTP protocol packetizer
│   ├── rp_rtp_assembler.c / .h  # NAL unit reassembly from RTP packets
│   ├── rp_rtcp.c / .h           # RTCP feedback & Picture Loss Indication (PLI)
│   └── rp_video_stream.c / .h   # Video frame ring buffer & pipeline
│
├── src/                         # Daemon host & Linux OS integration (from rPlayHub host-c/)
│   ├── cdhost.c                 # Main daemon event loop & connection lifecycle
│   ├── api_server.c / .h        # JSON-RPC server (port 9876) for automation
│   ├── media.c / .h             # Screen mirroring streamer & video pipe
│   ├── imd.c                    # libimobiledevice / usbmuxd connection pooling
│   ├── ddi.c / .h               # Dynamic DeveloperDiskImage (DDI) mounter
│   ├── tunio.c                  # Linux kernel /dev/net/tun interface
│   ├── usernet.c / .h           # CDTunnel IPv6 user/kernel packet bridge
│   ├── tls_openssl.c            # OpenSSL TLS transport wrapper
│   └── compat.h                 # libplist 2.3+ & POSIX compatibility shims
│
├── scripts/
│   └── sync_rplayhub.sh         # Reproducible importer from upstream rPlayAI/rPlayHub
│
├── Makefile                     # Standalone Linux / macOS build configuration
├── LICENSE                      # Upstream project license
└── README.md                    # Architecture and maintenance documentation
```

---

## Summary of Cesium Changes Over Upstream

The Git history isolates unmodified upstream code from Cesium modifications:
- **`upstream` branch / initial commit (`v0.1.0-upstream`):** Pure, unmodified upstream files imported from `rPlayAI/rPlayHub` (`fe6a7a9`) plus `scripts/sync_rplayhub.sh`.
- **Subsequent commits on `main`:** Cesium modifications stacked directly on top of upstream as normal Git commits (view full delta anytime via `git diff upstream..main`):
  1. **Core Protocol, H.265 & RTCP Fixes** (`core/rp_http2.c`, `core/rp_media_offer.c`, `core/rp_remotexpc.h`, `core/rp_rtcp.c`, `core/rp_xpc.h`, `core/test_rp_remotexpc.c`): RFC 7540 socket timeout guards, native Retina locking (`RVRA1`), and startup PLI keyframe requests.
  2. **Native Linux Kernel TUN Networking** (`src/tunio.c`, `src/usernet.h`): Native `/dev/net/tun` interface handling and persistent IPv6 link-local routing (`fe80::/64`).
  3. **Multi-Device Scaling & VRF Bypass** (`src/cdhost.c`): Dynamic TCP/UDP port multiplexing, `SO_BINDTODEVICE` VRF bypass, and network namespace (`netns`) support.
  4. **Digitizer Touch, Indigo HID & JSON-RPC API** (`src/api_server.c`, `src/api_server.h`): Calibrated edge-flick home/switcher timing, Indigo HID keystroke/menu injection, dynamic RSD service refresh, `app_invoke` retry recovery, and extended `launch_app` timeouts.
  5. **Video Stream Stability & Rate Control** (`src/media.c`): Constant bitrate lock (`RCTL=0`), periodic 1.0s RTCP PLI refresh, and non-blocking ring-buffer eviction.
  6. **Dynamic DDI Discovery & System Compatibility** (`src/ddi.c`, `src/ddi.h`, `src/compat.h`, `src/imd.c`, `src/tls_mbedtls.c`): Multi-path DDI discovery and `libplist` 2.3+ compatibility shims.
  7. **Standalone Build System** (`Makefile`): Unified `pkg-config` Makefile compiling `bin/cesium-engine`.

---

## Building `cesium-engine`

### Prerequisites

#### Fedora / RHEL / CentOS / LANforge
```bash
sudo dnf install -y gcc make libimobiledevice-devel libplist-devel openssl-devel zlib-devel usbmuxd
```

#### Ubuntu / Debian
```bash
sudo apt-get update
sudo apt-get install -y build-essential libimobiledevice-dev libplist-dev libssl-dev zlib1g-dev usbmuxd
```

### Compilation

```bash
git clone https://github.com/sunil1306-ps/cesium-engine.git
cd cesium-engine
make -j$(nproc)
```

Output binary:
```
bin/cesium-engine
```

---

## Syncing With Upstream `rPlayHub`

`scripts/sync_rplayhub.sh` pulls unmodified files (`core/`, `host-c/` -> `src/`, `host-c/Makefile` -> `Makefile`, `LICENSE`) from `https://github.com/rPlayAI/rPlayHub.git` (or a local checkout):

### Option 1: Merge workflow (preserves commit SHAs & submodule pointers)
```bash
git checkout upstream
./scripts/sync_rplayhub.sh /path/to/rPlayHub   # or omit path to clone upstream HEAD
git add -A
git commit -m "chore: sync upstream rPlayHub (<new-sha>)"

git checkout main
git merge upstream
make -j$(nproc)
```

### Option 2: Rebase / patch-stack workflow (if keeping a linear stack on top of commit 1)
```bash
git tag pre-rebase-backup
git format-patch <old-upstream-commit>..main -o /tmp/cesium-patches

# Refresh the upstream commit, then re-apply or rebase patches 2+ on top:
# git am /tmp/cesium-patches/*.patch   (or: git rebase --onto <new-upstream-commit> <old-upstream-commit> main)
make -j$(nproc)
```

---

## JSON-RPC Automation API (Port 9876)

When `cesium-engine` is launched for a connected device, it opens a local JSON-RPC socket on port `9876` (or a dynamically allocated port):

```json
// Hardware Touch Tap
{"jsonrpc": "2.0", "id": 1, "method": "tap", "params": {"fx": 0.50, "fy": 0.50}}

// Indigo HID Home Navigation
{"jsonrpc": "2.0", "id": 2, "method": "home", "params": {}}

// Full XML Accessibility Hierarchy Dump (< 80ms)
{"jsonrpc": "2.0", "id": 3, "method": "get_tree", "params": {}}

// Launch Application by Bundle ID
{"jsonrpc": "2.0", "id": 4, "method": "launch_app", "params": {"bundle_id": "com.google.ios.youtube"}}
```

---

## License & Intellectual Property Notice

- **Upstream C Code:** Portions derived from [rPlayHub](https://github.com/rPlayAI/rPlayHub) are licensed under their respective original open-source terms (see [LICENSE](LICENSE)).
- **Cesium Modifications:** Additional commits maintained in `cesium-engine` by `sunil1306-ps`.
