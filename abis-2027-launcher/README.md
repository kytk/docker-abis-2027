# ABiS Lin4Neuro launcher

Double-click launchers that hide the `docker` command line from tutorial
participants. `abis-2027-launcher-windows/` and `abis-2027-launcher-macos/`
contain the same four steps; only the platform-specific parts differ.
A fifth step changes Docker's resources from a script, which works
differently on each platform: `4_Configure_WSL` on Windows,
`4_Configure_Docker` on macOS (see below).

**Distribution.** The launchers are developed here but distributed from
<https://github.com/kytk/abis-web-2027>: the three archives (macOS, Linux,
Windows) are attached to a GitHub Release of that repository, and
participants fetch them with the one-liners in `INSTALL_macos.md` /
`INSTALL_linux.md` / `INSTALL_windows.md`:

| Platform | URL |
|---|---|
| macOS | `https://github.com/kytk/abis-web-2027/releases/latest/download/abis-2027-launcher-macos.tar.gz` |
| Windows | `https://github.com/kytk/abis-web-2027/releases/latest/download/abis-2027-launcher-windows.zip` |

The scripts themselves are not committed to `abis-web-2027`; only the release
assets are. See "Before distributing" step 5.

| Script | When | What it does |
|---|---|---|
| `0_Check_Environment` | before the course | Writes `abis_check_result.txt`: OS, RAM, disk, Docker VM memory/CPU/disk, whether the image is present. Starts Docker if the engine is down (the dialog only has OK), because none of the Docker figures can be measured without it. Participants send this file if something is wrong. |
| `1_Download_Image` | before the course, and to update | Confirms, then `docker pull` - **every time, also when the image is already there**. Compares the image ID before and after the pull to tell an update from a copy that was already current, and offers to delete the build it replaced. |
| `2_Start_Lin4Neuro` | every session | Docker check -> image check -> share folder dialog -> `docker run --rm` -> wait for HEALTHCHECK -> open noVNC. |
| `2_Use_Terminal` | while Lin4Neuro is running, for command-line work | `docker exec -it -u brain ... abis tmux -u new-session -A -D -s abis` in the share folder. Opening it again returns to the same screen. Refuses (and points to `2_Start_Lin4Neuro`) if the container is not running. |
| `3_Stop_Lin4Neuro` | every session | `docker stop` (the container is removed by `--rm`), then offers to quit Docker Desktop. |
| `4_Configure_WSL` (Windows) | when `0_Check_Environment` says the memory is too small | Shows a fixed menu, one item per run: apply the recommended settings (memory, swap), choose the amount of memory, or restore the original settings. Edits `[wsl2]` in `%USERPROFILE%\.wslconfig` and restarts WSL. |
| `4_Configure_Docker` (macOS) | when `0_Check_Environment` says the memory is too small or Rosetta is off, or an exFAT share folder gives write errors | Shows a fixed menu, one item per run: apply the recommended settings (memory, swap, Rosetta), choose the amount of memory, turn on Rosetta (Apple Silicon), choose VirtioFS / gRPC FUSE, or restore the original settings. Docker Desktop's `settings-store.json` is edited and Docker Desktop restarted. |
| `9_Update_launcher` | when a new launcher is announced | Downloads the published archive, compares `VERSION.txt`, asks, and replaces the launcher files. Points to `1_Download_Image` if the image tag changed. |

## Design decisions

- **Disposable containers.** `docker run --rm` every time, and the share folder
  is chosen on every start. Nothing is installed inside the container during
  the course, so there is no state worth keeping - and a changed drive letter
  or a moved folder can never break a stored container.
- **Fixed image tag** (`kytk/abis-2027:26.12`), never `latest`, so that every
  participant runs the same environment for the whole season.
- **`1_Download_Image` always pulls.** The tag is fixed, but the image behind
  it is rebuilt during the season, so "the image is here" does not mean "the
  image is current". The pull transfers only the layers that changed, and the
  image ID from before it is compared with the one after, which is how the
  script knows what to report - docker's own output is localised. Two
  consequences are handled there: a pull that fails while a usable copy is
  already present is reported as "could not check for updates", not as an
  error; and after a successful update the build that was replaced is still on
  disk, untagged, taking its full ~38 GB, so the script offers to remove it
  (with `docker image rm`, no `-f`, which refuses while a container uses it).
- **Whole-GB requirements are compared after rounding.** Docker reports the
  memory of its VM minus the VM's own overhead - 8 GB assigned arrives as
  7.9 GB - and Windows reports installed RAM minus what the hardware reserves.
  Comparing those figures directly told correctly configured machines to raise
  a setting that was already at 8 GB. The exact figure is still displayed.
- **Docker's memory on Windows is set in `.wslconfig`, by a script.** With the
  WSL 2 backend (the default, and the only one on Windows Home) Docker
  Desktop's Settings -> Resources has no memory slider: the engine runs in the
  WSL 2 utility VM, which is sized by the `[wsl2]` section of
  `%USERPROFILE%\.wslconfig` (defaults: memory 50 % of RAM, swap 25 %).
  `4_Configure_WSL` sets `memory` to half of the RAM under 16 GB (the default,
  so Windows stays usable), otherwise RAM - 8 GB up to 32 GB
  (8 -> 4, 12 -> 6, 16 -> 8, 32 -> 24, 40+ -> 32), and `swap` to at least
  8 GB; neither is lowered by this recommended set. Another amount of memory
  can be chosen from a list (from 16 GB of RAM, up to RAM - 4 GB). The menu
  is the same as in `4_Configure_Docker` below:
  - every other line of an existing file is kept, and the participant's file
    is copied to `.wslconfig.abis-backup` once, before the first change;
  - a marker comment in `[wsl2]` records that the launcher changed it; "undo" in
    the menu restores the backup, or deletes the file if there was none;
  - the file is written as UTF-8 without BOM - PowerShell 5.1's `Out-File`
    would write UTF-16, which WSL cannot read;
  - the change needs `wsl --shutdown`, which also stops every other WSL
    distribution, so the script asks first, refuses while Lin4Neuro is
    running, quits Docker Desktop before the shutdown and restarts it after.
  With the Hyper-V backend (detected from the engine's kernel, `linuxkit`
  instead of `...-WSL2`) `.wslconfig` has no effect and the script points to
  Settings -> Resources -> Advanced instead.
- **Docker's resources on macOS are set in `settings-store.json`, by a
  script.** Docker Desktop for Mac has sliders for all of it, but walking
  participants through the settings screens is slower than a double-click.
  `4_Configure_Docker` edits
  `~/Library/Group Containers/group.com.docker/settings-store.json`
  (Docker Desktop 4.35+; key names checked on a real Mac on 2026-10-13):
  `MemoryMiB` = the same target as on Windows (or an amount
  chosen from a list, up to RAM - 4 GB from 16 GB of RAM), `SwapMiB` = 4096
  if smaller, and on Apple Silicon `UseVirtualizationFrameworkRosetta` =
  true - only when `UseVirtualizationFramework` is not false and Rosetta 2 is
  installed (`pgrep oahd`). `FileSharingTypeMac` = `grpcfuse` (default
  `virtiofs`; key checked on a real Mac on 2026-12-20) is a menu item of its
  own and not part of the recommended settings: it is for participants whose exFAT share folder gives
  write errors (on macOS 26.6 and later, VirtioFS cannot open an existing
  file on exFAT for writing - `../LOG.md` section 20); connected exFAT drives
  are named in that dialog. The menu is an AppleScript `choose from list`
  (single selection) that always shows the same items: one that is already
  set says so. Until 2026-12-27 such items were hidden and changed ones turned
  into an undo, which tutors found confusing (`../LOG.md` section 31).
  `settings-store.json` is an internal file, not a documented interface, hence:
  - only those keys are touched; the JSON is edited with
    `lib/docker_settings.js` through `osascript -l JavaScript` (part of every
    macOS - no jq or python3 needed), which keeps every other key and writes
    atomically. The same file runs under Node.js for testing;
  - Docker Desktop is quit first (it keeps its settings in memory and writes
    them back on quit) and started again afterwards if it was running;
    refused while Lin4Neuro runs;
  - the original values of exactly the changed keys are saved to
    `~/.abis-docker-settings` before writing; a later change of the
    same key does not touch the saved value. "Undo" in the menu restores all
    of them at once and removes the file.
    Restoring the keys, rather than a copy of the whole file, keeps whatever
    Docker Desktop itself changed in the meantime.
  - after the restart the settings and the engine's memory are read back, and
    the participant is warned if Docker Desktop did not take the new values.
  The virtual disk size (`DiskSizeMiB`) is only reported, with advice to
  raise it in the GUI: shrinking it deletes every image, and whether an
  edited value is grown in place has not been tested.
- **`127.0.0.1:6080`,** not `0.0.0.0:6080`: the desktop has a published
  password, so it must not be reachable from the local network.
- **Docker Desktop is started by the scripts.** `0`, `1` and `2` launch it if
  the engine is not answering and poll `docker info` until it is (up to 180 s),
  instead of telling the participant to go and start it themselves. `3` does
  not - there is nothing to stop if Docker is down.
- **Waiting is done with the image's HEALTHCHECK** (`docker inspect
  --format '{{.State.Health.Status}}'`), which turns healthy only after the
  window manager is up *and* noVNC answers. No fixed sleep, no port guessing.
- **Start and stop are separate files** so that "clicking it again" cannot
  stop a running session by accident.
- **English code, Japanese messages.** Comments, identifiers and file names
  are English (file names stay ASCII so that they survive zipping and copying
  between platforms); every message shown to a participant is Japanese.

### `2_Use_Terminal`

Ported from the BMB launcher (`l4n-BMB/bmb-2027-launcher`) on 2026-12-26, on
all three platforms. It joins the running container and never starts one, so
the share folder and GPU mode are those of `2_Start_Lin4Neuro`.

- `-u brain`: `startup.sh` runs as root, so root is `docker exec`'s default.
- tmux starts brain's shell as a login shell: `~/.profile` sources `~/.bashrc`
  (FreeSurfer, FSL, ...).
- `TERMINAL_ENV_ARGS` / `$Script:TerminalEnvArgs` in `common.*`: `DISPLAY` and
  the input-method variables, as `build/init/supervisord.conf` gives the
  desktop session. `LANG` / `LC_COLLATE` are ENV in the image.
- Closing the window does not stop what runs in the shell, and opening it again
  returns to the same screen: the tmux server lives in the container. `-A`
  attaches if the session exists; `-D` detaches other clients, because docker
  leaves the tmux client of a closed window running. So there is one terminal
  at a time; for more, `Ctrl+b c` in tmux or the terminal on the desktop.
- tmux and `/etc/tmux.conf` (`build/desktop/tmux.conf`) are in the image since
  2026-12-26. With an older image the launcher asks for `1_Download_Image`, so
  **push the image before publishing the launcher**.
- Windows: the `.bat` reopens itself in Windows Terminal if installed, and the
  `.ps1` switches the console to UTF-8 (`chcp 65001`) before `docker exec`.

### `9_Update_launcher`

Fetches the same archive as the `INSTALL_*.md` one-liner (`UPDATE_URL` in
`common.sh`, `$Script:UpdateUrl` in `common.ps1`), so nothing else has to be
published. `make_release.sh` stops if these URLs or the ones in `INSTALL_*.md`
do not match `RELEASE_URL`.

- It updates only if the published `version:` is **newer**. An archive
  replaced under the same version number is not picked up: give it a new one.
- It refuses to run without `VERSION.txt`, i.e. in this source folder.
- Nothing is changed until the archive has been downloaded, extracted and
  checked. `VERSION.txt` is copied last, so an interrupted update is repaired
  by running it again.
- `[0-9]_*` scripts and files in `lib/` that the new version no longer has are
  deleted; other files in the folder are kept.
- It replaces itself while running. `bash` and PowerShell have read the script
  by then, but `cmd.exe` reads a `.bat` line by line: `9_Update_launcher.bat`
  is therefore one `( ... exit /b )` block. Keep it that way.
- Launchers released before this script existed need the one-liner once more.

### Encoding rules - do not change these by accident

| File | Encoding | Why |
|---|---|---|
| `abis-2027-launcher-windows/lib/*.ps1` | **UTF-8 with BOM** | Windows PowerShell 5.1 reads a BOM-less `.ps1` using the system ANSI code page (CP932 on a Japanese Windows) and would show mojibake. |
| `abis-2027-launcher-windows/*.bat` | **Shift-JIS (CP932), CRLF** | `cmd.exe` renders console output in the OEM code page, which is 932 on a Japanese Windows. Same convention as `setup.bat` in this repository. |
| `abis-2027-launcher-macos/**` | **UTF-8, no BOM** | Terminal.app and bash 3.2 are UTF-8; a BOM would be executed as part of the first line. |
| `abis_image_history.txt` | ASCII | Written by `1_Download_Image`: IDs of the images it had before each pull. With the containerd image store a replaced build has neither tag nor repository name left, and this is the only way to offer it for removal later. Remembered images that have a tag are never touched. Not in the archives. |
| `abis_check_result.txt` | UTF-8 (BOM on Windows) | Written by the check script; opens correctly in Notepad and in chat clients. |

One section is deliberately **English**: `[WSL2]` in the environment check.
`wsl.exe` writes UTF-16LE and localises its labels, so on a Japanese Windows
that text arrives mis-decoded through the console code page. The section is
built from ASCII values only - version numbers matched by a regular
expression, and distribution names from `wsl -l -q` / `wsl -l --running -q`,
which print no header and no localised state column.

To edit a `.bat`, convert to UTF-8 first and convert back afterwards:
`nkf -w in.bat > tmp` ... `nkf -s -Lw tmp > out.bat`.

## Before distributing

1. Push the image and set the tag in **both** config files:
   - `abis-2027-launcher-windows/lib/common.ps1` -> `$Script:ImageTag`
   - `abis-2027-launcher-macos/lib/common.sh` -> `IMAGE_TAG`
   - `abis-2027-launcher-linux/lib/common.sh` -> `IMAGE_TAG` (not checked by
     `release_common.sh` - see "Linux" below)
2. Tell the participants to run `1_Download_Image` again. It is what picks up
   a rebuilt image; `2_Start_Lin4Neuro` deliberately never pulls.
3. Check the download size and time shown in the confirmation dialog
   (`ImageSizeText` / `IMAGE_SIZE_TEXT`, `ImageTimeText` / `IMAGE_TIME_TEXT`).
   For `26.12` these are "about 20 GB" (measured: 18.3 GB compressed) and
   "40-60 minutes"; re-measure if the image is rebuilt.
4. Build the three archives with one version number. This normally runs on
   Ubuntu (since 2026-12-20); a Mac works too. The platform differences
   (`cp`, `tar`, the attribute check) are in `release_common.sh`. Ubuntu needs
   `sudo apt install git curl zip unzip xxd libarchive-tools` (bsdtar is in
   `libarchive-tools`); the script lists anything missing:

   ```
   ./make_release.sh                # version = today, YYYY.MM.DD
   ./make_release.sh 2026.10.13.2   # or explicitly
   ```

   Without an argument the version is today's date; if a release with that
   date already exists on `kytk/abis-web-2027`, `.2`, `.3`, ... is appended.
   The script asks before building when the launcher folder has
   uncommitted changes (commit first, so that the commit recorded in
   `VERSION.txt` describes the archive). It then runs the three archive
   scripts (`make_macos_tarball.sh`, `make_linux_tarball.sh`,
   `make_windows_zip.sh`), which can also be run on their own. The two tar.gz
   archives share `release_build_tgz` in `release_common.sh`; the Linux one
   has owner and group `root:0` and no `.command` files, and is otherwise
   built like the macOS one.

   Each archive gets two generated files, written only into the staging copy
   (never into the source folder) by `release_common.sh`:

   - `VERSION.txt` - ASCII only: `version`, build time, git commit (with
     `(dirty)` if there were uncommitted files), image, release page URL.
     The launchers read its `version:` line and show it in every title and in
     `abis_check_result.txt` ("ランチャーの版"), so a tutor can tell from a
     participant's report which launcher they have. Without the file (scripts
     run from the repository) the version shows as `dev`.
   - `README.txt` - for participants, in Japanese, from
     `templates/README-<platform>.txt` (`@VERSION@`, `@BUILT@`, `@IMAGE@`,
     `@URL@` are filled in). UTF-8 + LF on macOS; UTF-8 with BOM + CRLF on
     Windows, like the scripts.

   The macOS and Windows archives are packed **differently on purpose**, so that each platform's way of
   extracting produces exactly one `abis-2027-launcher-*` folder and nothing
   nested inside it. Both are uploaded as GitHub Release assets of
   `kytk/abis-web-2027` (step 5); the one-liners in `INSTALL_*.md` use
   `releases/latest/download/...`, so the URL never changes between
   releases.

   - **Windows - no folder inside the archive.** Explorer's "Extract All"
     already creates a folder named after the zip, so an archive that also
     contains `abis-2027-launcher-windows/` extracts to
     `abis-2027-launcher-windows\abis-2027-launcher-windows\`. The *contents*
     are packed by:

     ```
     ./make_windows_zip.sh
     ```

     which also enforces the encoding rules below (a `.bat` with a BOM, in
     UTF-8 or with LF line ends, or a `.ps1` without a BOM, stops the build)
     and checks that bsdtar - the same libarchive as Windows' `tar.exe` -
     extracts it byte for byte.

     Participants install with the PowerShell one-liner in
     `INSTALL_windows.md`: `curl.exe` and `tar.exe` (built into Windows 10
     1803 and later) write no Mark of the Web, so SmartScreen never warns and
     no "Unblock" step is needed. It stays a zip, not a tar.gz, because the
     fallback - download in a browser, Properties -> Unblock, "Extract All" -
     must work on Windows 10, whose Explorer cannot open a tar.gz. The
     one-liner writes the zip to `%TEMP%` first: a PowerShell 5.1 pipe would
     corrupt binary data, and 5.1 has no `&&`, hence `if ($?) { ... }`.

   - **macOS - a tar.gz fetched with curl, not a zip.** A zip downloaded in a
     browser gets `com.apple.quarantine`, Archive Utility copies it onto every
     extracted file, and Gatekeeper then blocks each unsigned `.command`
     separately - on macOS 15 only through System Settings -> Privacy &
     Security -> "Open Anyway". `curl` and `tar` set no quarantine, so
     participants install with the one-liner in `INSTALL_macos.md` and nothing
     is ever blocked. Build the archive (Ubuntu or Mac) with:

     ```
     ./make_macos_tarball.sh
     ```

     It copies the folder without extended attributes (macOS `tar` would
     otherwise pack them as `._*` entries - including `com.dropbox.attrs` from
     this Dropbox folder, or a quarantine flag if one is present), drops
     `.DS_Store` and `abis_check_result.txt`, sets scripts to 755, and verifies
     the result. On a Mac it packs with BSD `tar --no-mac-metadata --no-xattrs`
     and checks the extracted files with `xattr -lr`. On Ubuntu it packs with
     GNU `tar --format=ustar` (owner `root:0`, group `wheel:0`), a format with
     no room for attributes, and checks that the archive has no pax headers.
     A build on Ubuntu was compared with the last Mac build: same entries,
     modes and owners.

   `zip` adds to an existing archive instead of replacing it, so delete the old
   `.zip` first. The Windows zip must not contain `abis_check_result.txt`
   (written by `0_Check_Environment` when it is run from the folder).

5. Test the archives on a clean machine of each platform - see `TESTING.md`.

6. Publish them (needs `gh`, logged in with write access to
   `kytk/abis-web-2027`; runs on macOS or Linux):

   ```
   ./publish_release.sh             # new release launcher-<version>
   ./publish_release.sh --replace   # overwrite the files of that release
   ```

   The version is read from `VERSION.txt` inside the three archives - never
   typed in - and the script stops if they disagree, if the release
   already exists (unless `--replace`), or if `gh` is missing or logged out.
   It shows the tag, commit, image and sha256 of all three files and asks before
   publishing. The release is created with `--latest`: `releases/latest`
   resolves only to the newest release that is neither a draft nor a
   pre-release. Afterwards it downloads all three files through the URLs in
   `INSTALL_*.md` and compares the checksums (with `--replace`, through the
   release's own tag URL, since it may not be the latest).

   Then install once with the one-liners in `INSTALL_*.md` and check that
   `README.txt` and the window titles show the new version.

## Linux

`abis-2027-launcher-linux/` has the same steps as `0`-`3` as plain `.sh`
files run from a terminal (`bash 2_Start_Lin4Neuro.sh [share-folder]`), plus
`2_Start_Lin4Neuro_GPU.sh` (below) and `9_Update_launcher.sh`. It is
terminal-only: questions are `[y/N]`, and the share folder is an argument or
typed in (Tab completion, an absent folder can be created). It assumes Docker
Engine installed natively (Docker Desktop for Linux is only noted in the
check), so:

- there is no `4_Configure_*`: there is no VM, Docker uses the host's memory
  and CPUs directly; `0_Check_Environment` checks those instead;
- a stopped engine is started with `sudo systemctl start docker` (after
  asking), and "permission denied" leads to `usermod -aG docker` instructions;
- `3_Stop_Lin4Neuro` does not stop the engine;
- `1_Download_Image` keeps the PC awake with `systemd-inhibit` when polkit
  allows it.

**The share folder's owner.** The image's `startup.sh` runs
`chown -R brain:brain /home/brain/share` (uid 1000) at every start. Docker
Desktop hides that on macOS/Windows, but with native Docker it changes the
host files. Hence `2_Start_Lin4Neuro` refuses `/`, `$HOME` and system folders
as share folder, and asks before continuing when the user's uid is not 1000
(also reported by `0_Check_Environment`).

**GPU.** `2_Start_Lin4Neuro_GPU.sh` runs the same `lib/start_lin4neuro.sh`
with `ABIS_GPU=1`, which adds `--gpus all` to `docker run`. Before starting
it checks the host: `nvidia-smi -L` must work, and `nvidia-ctk` or
`nvidia-container-runtime-hook` (NVIDIA Container Toolkit) must exist;
otherwise it explains what to install and stops. A `docker run` failure in
GPU mode points to `nvidia-ctk runtime configure --runtime=docker`. After the
desktop is up it runs `nvidia-smi -L` inside the container and reports the
GPU or warns. The GPU is fixed when the container is created, so reconnecting
to a running container warns when the mode differs (`HostConfig.DeviceRequests`).
In the image the CUDA builds of FSL use it (`eddy_cuda`, `bedpostx_gpu`,
`probtrackx2_gpu`, `xfibres_gpu`, `mmorf_cuda`; `eddy_cuda` resolves the
host's `libcuda.so.1`). `eddy_cuda` is only in `$FSLDIR/bin`, not on PATH;
`eddy` picks it when there is a GPU, so participants are told to run `eddy`.
`eddy` and `bedpostx_gpu` were seen computing on the RTX 5060 Ti (2026-12-26).
FreeSurfer's PyTorch is the CPU build (`torch 2.1.2+cpu`), so SynthSeg /
SynthMorph do not use the GPU. Checked on Ubuntu 24.04
with an RTX 5060 Ti and NVIDIA Container Toolkit 1.20.3 on 2026-12-20.

**Release.** `make_release.sh` builds `abis-2027-launcher-linux.tar.gz` with
the other two (`make_linux_tarball.sh`), with `VERSION.txt` and a Japanese
`README.txt` (`templates/README-linux.txt`); participants install with the
one-liner in `INSTALL_linux.md`. None of the problems the macOS and Windows
archives work around (quarantine, Mark of the Web, encodings) exist on Linux;
it is built the same way for the version stamp, fixed modes and a clean
copy.

## Files

```
make_release.sh          build the three archives with one version (Ubuntu or Mac)
make_macos_tarball.sh    build the macOS archive (called by make_release.sh)
make_linux_tarball.sh    build the Linux archive (called by make_release.sh)
make_windows_zip.sh      build the Windows archive (called by make_release.sh)
publish_release.sh       publish them as a release of kytk/abis-web-2027
release_common.sh        version and VERSION.txt / README.txt generation
templates/README-*.txt   participants' README.txt, per platform

abis-2027-launcher-windows/       abis-2027-launcher-macos/
  0_Check_Environment.bat           0_Check_Environment.command
  1_Download_Image.bat              1_Download_Image.command
  2_Start_Lin4Neuro.bat             2_Start_Lin4Neuro.command
  2_Use_Terminal.bat                2_Use_Terminal.command
  3_Stop_Lin4Neuro.bat              3_Stop_Lin4Neuro.command
  4_Configure_WSL.bat               4_Configure_Docker.command
  9_Update_launcher.bat             9_Update_launcher.command
  (VERSION.txt, README.txt)         (VERSION.txt, README.txt)
  lib/common.ps1                    lib/common.sh
  lib/check_environment.ps1         lib/check_environment.sh
  lib/pull_image.ps1                lib/pull_image.sh
  lib/start_lin4neuro.ps1           lib/start_lin4neuro.sh
  lib/open_terminal.ps1             lib/open_terminal.sh
  lib/stop_lin4neuro.ps1            lib/stop_lin4neuro.sh
  lib/configure_wsl.ps1             lib/configure_docker.sh
  lib/update_launcher.ps1           lib/update_launcher.sh
                                    lib/docker_settings.js
```

The `.bat` files exist only because `.ps1` files open in Notepad when
double-clicked; each one calls its `.ps1` with
`-NoProfile -ExecutionPolicy Bypass`, which applies to that process only and
changes no system setting.
