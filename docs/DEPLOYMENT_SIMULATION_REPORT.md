# DEPLOYMENT SIMULATION AND REPRODUCIBILITY AUDIT REPORT

**Repository**: `https://github.com/Amatrasu66/arch-files.git`  
**Target Reference System**: Arch Linux (x86_64, Linux Kernel 6.12 LTS, Wayland / Niri)  
**Evaluated Commit**: `21e747d4b3407d6d55e66e15656b67035fa31089` (`21e747d`) on branch `main`  
**Audit Date**: 2026-11-14  
**Audit Status**: **CONDITIONALLY READY**

---

## EXECUTIVE SUMMARY

An independent end-to-end deployment simulation and reproducibility audit was performed on `arch-files` to determine whether a completely new user or autonomous AI agent can clone this repository and reproduce the documented Arch Linux desktop configuration safely, reliably, and deterministically.

All deployment operations, package dependency analyses, git patch synchronizations, and uninstallation routines were tested under **strict isolation boundaries** using disposable environments (`/tmp/...`), simulated non-root user sessions, and dry-run execution engines. **Zero modifications were made to the running host configuration, host packages, host services, or git tracking status.**

### Overall Verdict: CONDITIONALLY READY
- **Configuration Orchestration & Symlink Management**: **100% PASS** across all three profiles (`minimal`, `default`, `development`).
- **Module Independence**: **100% PASS** across all 13 individual module units.
- **Upstream Modesty Reconstruction**: **100% PASS** (clean clone from scratch, commit checkout `690af8b`, patch application, custom additions injection, Python compilation, and JSON/QML schema verification).
- **Safety, Backup, Restore & Uninstaller**: **100% PASS** (deterministic collision detection, `.bak.*` creation, dry-run safety, and bit-for-bit checksum restoration match).
- **Hardware & Live Desktop Status**: Conditioned upon target hardware tailoring (display output identifiers and resolution scaling) and live bare-metal/VM end-to-end graphical session startup. In accordance with audit instructions, live desktop interaction in an isolated VM/physical seat was **NOT TESTED** in this automated harness to preserve live host isolation.

---

## DETAILED AUDIT DOMAINS

### Domain 1: Baseline Verification & CI Integrity
- **Repository Cleanliness**: Verified `git status`. Working copy on branch `main` is completely clean with the three excluded unlicensed wallpapers (`cat-street.jpg`, `laundry.jpg`, `sushi.jpg`) remaining strictly untracked.
- **Tracked Assets**: 249 files tracked under git.
- **CI Status**: GitHub Actions Run ID `43608472834` passed 100% across both matrix jobs:
  - `validation-portable` (`ubuntu-latest`): Static linting, shell syntax, Python syntax (`sync_shortcuts.py` Py3.11 compatibility), JSON validation, and headless unit file structural verification.
  - `validation-arch-container` (`archlinux:base-devel`): Native Arch Linux package checks, KDL parsing (`niri validate`), and containerized systemd unit verification.

### Domain 2: Clean Install Simulation across Profiles
All three configuration profiles were executed in isolated, synthetic home environments (`HOME=/tmp/...` and dedicated `XDG_*` directories):

| Profile | Declared Modules | Packages Resolved | Manifest Status | Result |
| :--- | :--- | :--- | :--- | :--- |
| **minimal** | 6 modules (`system`, `environment`, `niri`, `terminal`, `launcher`, `shell`) | 37 packages (`pacman` + `aur`) | Verified (11 symlinks recorded in manifest) | **PASS** |
| **default** | 12 modules (all core desktop modules including `modesty`, `gtk`, `lockscreen`, `services`) | 77 packages (`pacman` + `aur`) | Verified (32 symlinks recorded in manifest) | **PASS** |
| **development**| 13 modules (default profile + `development` toolchains) | 83 packages (`pacman` + `aur`) | Verified (32 symlinks + dev toolchains verified) | **PASS** |

Package resolution via `scripts/install.sh --profile <name> --dry-run` successfully mapped all packages through `pacman` and `yay` without dependency conflicts or unresolvable targets.

### Domain 3: Module Independence
Each of the 13 modular deployment scripts in `scripts/modules/` was executed in an isolated, clean directory structure using `scripts/configure.sh --module <name>`:
1. `browsers.sh`: 2 symlinks deployed (`brave-flags.conf`, `mimeapps.list`). **PASS**
2. `development.sh`: Runtime prerequisites verified (Node.js, pnpm, Python uv/pipx, Neovim). **PASS**
3. `environment.sh`: 4 symlinks deployed (`environment.d`, `xdg-desktop-portal`). **PASS**
4. `file-manager.sh`: 2 symlinks deployed (`Thunar` configuration). **PASS**
5. `gtk.sh`: 7 symlinks deployed (`gtk-3.0`, `gtk-4.0`, `xsettingsd`). **PASS**
6. `launcher.sh`: 1 symlink deployed (`fuzzel.ini`). **PASS**
7. `lockscreen.sh`: 3 symlinks deployed (`swaylock`, `swayidle`, `lock-session`). **PASS**
8. `modesty.sh`: Modesty directory initialized and symlinked to `quickshell`. **PASS**
9. `niri.sh`: 1 symlink deployed (`config.kdl`). **PASS**
10. `services.sh`: 9 symlinks deployed (`systemd/user/*.service`). **PASS**
11. `shell.sh`: 3 symlinks deployed (`zshrc`, `bashrc`, `bash_profile`) + 1 template copy (`gitconfig`). **PASS**
12. `system.sh`: 5 symlinks deployed to `~/.local/bin/`. **PASS**
13. `terminal.sh`: 1 symlink deployed (`kitty.conf`). **PASS**

**Result**: Every module executed cleanly in isolation without throwing unmet dependencies or assuming other modules had been run prior.

### Domain 4: Upstream Modesty Reconstruction
A scratch reconstruction test was performed by cloning the upstream Modesty repository from `https://github.com/sandeepbist/Modesty.git`:
- **Base Commit Checkout**: Successfully pinned to commit `690af8b5905b166997ae0c6c57c44e7ad1f7aef6` (`690af8b`).
- **Patch Application**: `upstream/modesty/patches/modesty-customizations.patch` applied cleanly with 0 rejects across 38 files (+1,994 insertions, -1,045 deletions).
- **Custom Additions**: All 11 additions in `upstream/modesty/additions` were copied and verified present:
  - `modules/island/AiAgentPill.qml`
  - `modules/shortcuts/ShortcutReference.qml`
  - `scripts/ai-agent-status.py`
  - `scripts/sync_shortcuts.py`
  - `services/CommandHistory.qml`
  - `services/CommandProviders.js`
  - `services/Compositor.qml`
  - `integrations/compositor/capabilities.json`
  - `integrations/compositor/CompositorAdapter.qml`
  - `integrations/compositor/NiriAdapter.qml`
  - `config/shortcuts/shortcut_registry.json`
- **Integrity Validation**:
  - Python scripts syntax checked with `py_compile`: **PASS**
  - JSON registries verified with `json.tool`: **PASS**
  - QML structural scan (brace balance and syntax): **PASS**
  - QuickShell syntax verification: **PASS**

### Domain 5: Safety, Backup, Collision Handling, Restore & Uninstallation
Safety mechanisms were tested under simulated file collisions:
1. **Pre-Existing File Collision**: Dummy user configurations for Niri and Kitty were staged in `$HOME/.config`.
2. **Automatic Collision Handling**: `configure.sh` safely backed up colliding files to timestamped `.bak.<timestamp>` files rather than silently destroying them.
3. **Backup Utility (`scripts/backup.sh`)**: Created full timestamped snapshots of all target paths into `~/.config-backup-<timestamp>`.
4. **Dry-Run Uninstaller (`scripts/uninstall.sh --dry-run`)**: Accurately previewed exactly 11 managed symlinks without removing any files.
5. **Real Uninstaller (`scripts/uninstall.sh --confirm`)**: Cleanly removed all 11 managed symlinks while leaving unmanaged user scripts (`~/.local/bin/my-custom-script`) untouched.
6. **Restoration Utility (`scripts/restore.sh`)**: Restored the original pre-existing user configurations from the backup directory. A SHA-256 hash comparison confirmed **100% bit-for-bit identical restoration** (`46230f9bd3a29d2f46f84f051da584ce65cf6a8e861fdab352d882664499357f`).

### Domain 6: Portability Simulation
- **Path Portability**: Tested deployment under alternative home paths (`/tmp/arch-files-sim-69710/home-development`). Zero absolute path hardcodings remain in the deployed configurations.
- **Username Neutrality**: Scanned the codebase for hardcoded occurrences of the author's username (`amatrasu`). No hardcoded paths exist in any configuration templates or deployment scripts. All paths dynamically resolve through `$USER_HOME`, `$HOME`, or standard `XDG_*` environment variables.
- **Display Output Hardware**: Inspected `configs/niri/config.kdl`. Specific output blocks for `eDP-1` (scale 2) and `HDMI-A-1` (scale 1.4) are present for the reference ThinkPad E560.
  > [!NOTE] Portability Limitation: A secondary user on hardware with different connector names (e.g., `DP-1`, `eDP-2`, or virtual displays) must adjust output names in `~/.config/niri/config.kdl` or let Niri auto-detect outputs.

### Domain 7: Visual & Functional Verification Assessment
- **Niri Config Validation**: Passed validation using native `niri validate -c configs/niri/config.kdl`.
- **Systemd User Units**: Passed validation against `scripts/validate-units.py` with mock environments and in Arch container CI.
- **Physical Display & Session Assessment**: **NOT TESTED** in automated simulation. Live interactive testing was intentionally skipped to maintain the strict requirement of not interfering with the live running desktop session or altering host packages/services.

### Domain 8: AI Agent Reproducibility Audit
- **Self-Sufficiency**: An autonomous AI agent reading `README.md`, `AGENTS.md`, and the modular scripts can execute full deployments using standard flags (`--profile <name>`, `--dry-run`, `--confirm`).
- **Idempotency**: Re-running `configure.sh` multiple times over an existing deployment succeeds without generating duplicate symlinks or errors.
- **Pre-Flight Validation**: `scripts/validate.sh` provides agents with immediate automated feedback prior to running any real install commands.

---

## AUDIT SUMMARY TABLE

| Audit Domain | Method | Status | Notes |
| :--- | :--- | :--- | :--- |
| **Domain 1: Baseline & CI** | Git inspection & GitHub Actions API | **VERIFIED** | CI Run 43608472834 green on both Ubuntu & Arch. |
| **Domain 2: Clean Install** | Disposable `$HOME` across 3 profiles | **VERIFIED** | Minimal (37 pkgs), Default (77 pkgs), Dev (83 pkgs). |
| **Domain 3: Module Independence**| Isolated per-module execution | **VERIFIED** | All 13 module scripts operate independently. |
| **Domain 4: Modesty Reconstruction**| Scratch clone, patch & additions | **VERIFIED** | Commit `690af8b` cleanly patched; additions verified. |
| **Domain 5: Safety & Backup** | Collision injection & SHA-256 match | **VERIFIED** | 100% bit-for-bit identical restoration confirmed. |
| **Domain 6: Portability** | Path scan & username neutrality | **VERIFIED** | Fully parameterized; display outputs need manual tune. |
| **Domain 7: Live Interaction** | Nested compositor / Physical seat | **NOT TESTED** | Skipped to preserve host safety boundaries. |
| **Domain 8: Agent Usability** | CLI interfaces & documentation | **VERIFIED** | Comprehensive dry-run and profile CLI controls. |

---

## CONCLUSION & RECOMMENDATIONS

The `arch-files` repository is evaluated as **CONDITIONALLY READY**.

The repository is modular, safe, deterministic, and easily reproducible by both human users and AI agents. The only remaining steps prior to full bare-metal endorsement are:
1. Verifying display output detection on heterogeneous monitor setups.
2. Executing a live, interactive graphical session in an isolated virtual machine or secondary seat.
