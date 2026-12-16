# natsume

A personal Gentoo overlay providing multimedia encoders, command-line utilities and other packages for amd64.

Versioned ebuilds fetch tagged releases and verify their source archives against their Manifests. Live ebuilds fetch directly from their upstream Git repositories.

## Packages

| Package | Version | Subslot |
| --- | --- | --- |
| media-libs/svt-av1 | 4.3.1 | 4 |
| media-libs/libaom | 3.15.3 | 3 |
| media-libs/x265 | 4.4 | 224 |
| app-misc/ls-colors | 9999 (live) | — |

## Add the overlay

Run as root on Gentoo with a current Gentoo repository.

```sh
emerge -av app-eselect/eselect-repository dev-vcs/git
eselect repository add natsume git https://codeberg.org/vicfred/natsume.git
emaint sync -r natsume
```

If natsume is already registered, check its location with `portageq get_repo_path / natsume`. Keep one registration per machine. To switch from the local snapshot, back up its directory outside `/var/db/repos` and remove only its old repos.conf entry before adding the Git repository. You can retain the existing `@natsume` set and USE and keyword settings.

## Install

Choose individual packages with the `::natsume` suffix or follow the instructions below.

### Multimedia encoders

The optional `@natsume` set includes all three encoders and FFmpeg. FFmpeg comes from Gentoo.

Review the examples before copying them. They enable `~amd64` for three exact versions, the corresponding FFmpeg flags and 10-bit and 12-bit x265.

On a fresh system with directory-based Portage configuration, run as root.

```sh
repo=$(portageq get_repo_path / natsume)
cd "$repo/examples"
install -Dm644 package.accept_keywords /etc/portage/package.accept_keywords/natsume
install -Dm644 package.use /etc/portage/package.use/natsume
install -Dm644 natsume /etc/portage/sets/natsume
emerge -av1 @natsume
```

If either package configuration path is a regular file, merge the matching example lines into it instead. If you already have files named natsume, review the differences first.

The set includes FFmpeg for relinking after an x265 ABI change. Follow Portage's preserved-library instructions if prompted. The oneshot option leaves the world file unchanged.

### LS_COLORS

A collection of colour definitions for GNU `ls`, maintained at [Vicfred/LS_COLORS](https://github.com/Vicfred/LS_COLORS).

As this is a live ebuild, it must be explicitly accepted. Run as root on a system with directory-based Portage configuration.

```sh
echo '=app-misc/ls-colors-9999 **' \
    > /etc/portage/package.accept_keywords/ls-colors

emerge -av app-misc/ls-colors::natsume
```

If `package.accept_keywords` is a regular file, add the corresponding line to it instead.

Add the following to your `~/.zshrc` or `~/.bashrc`.

```sh
eval "$(dircolors -b /usr/share/ls-colors/LS_COLORS)"
```

The package installs the colour definitions without modifying users' shell configuration.

## Verify

### Multimedia encoders

As a normal user, run the following with ffmpeg and ffprobe on PATH.

```sh
bash "$(portageq get_repo_path / natsume)/verify.sh"
```

This tests SVT-AV1 at 10-bit 4:2:0, libaom at 10-bit 4:2:2 and x265 at 8-bit 4:2:0, 10-bit 4:2:2 and 12-bit 4:4:4. It checks runtime versions, decoded pixel formats and frame counts.

### LS_COLORS

```sh
dircolors -b /usr/share/ls-colors/LS_COLORS
```

To test the colour definitions in the current shell:

```sh
eval "$(dircolors -b /usr/share/ls-colors/LS_COLORS)"
ls --color=auto
```

## Update

Use `emaint sync -r natsume` or your normal `emerge --sync`.

Sync updates ebuilds. The optional set and keyword files are local copies and select exact versions. Review changes under examples before adopting new versions. The set applies when invoked and does not block normal world upgrades.

To rebuild LS_COLORS from the latest upstream Git revision, run as root:

```sh
emerge -av1 app-misc/ls-colors::natsume
```

Alternatively, rebuild all installed live packages:

```sh
emerge -av @live-rebuild
```

## Development

Keep the development checkout separate from the Portage-managed repository.

As a normal user:

```sh
mkdir -p ~/src
git clone https://codeberg.org/vicfred/natsume.git ~/src/natsume
cd ~/src/natsume
```

Use `~/src/natsume` to develop, validate, commit and push changes. Keep `/var/db/repos/natsume` under Portage's management.

Install the quality assurance tools as root:

```sh
emerge -av dev-util/pkgcheck
```

Run repository-wide checks as a normal user:

```sh
cd ~/src/natsume
pkgcheck scan
```

Commit and push changes from the development checkout. Once the changes have been pushed, synchronise the Portage-managed repository as root:

```sh
emaint sync -r natsume
```

There is no need to change the ownership of the Portage-managed repository or run Git commits as root.

## Maintenance

- Run `pkgcheck scan` with a current Gentoo tree before committing changes.
- Update the relevant Manifest, examples and version checks together when bumping versioned packages.
- Check upstream changes periodically for live ebuilds.
- Keep package-specific installation and verification instructions up to date.

Report issues on [Codeberg](https://codeberg.org/vicfred/natsume/issues) with the failing command and relevant build log.

## Licence

Ebuilds are distributed under GPL-2. See COPYING. Some ebuilds are adapted from Gentoo. The upstream projects retain their respective licences.
