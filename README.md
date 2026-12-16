# natsume

A Gentoo overlay for AV1 and HEVC encoders on amd64. Each ebuild fetches a tagged release and verifies it against its Manifest.

| Package | Version | Subslot |
| --- | --- | --- |
| media-libs/svt-av1 | 4.3.1 | 4 |
| media-libs/libaom | 3.15.3 | 3 |
| media-libs/x265 | 4.4 | 224 |

## Add the overlay

Run as root on Gentoo with a current Gentoo repository.

```sh
emerge -av app-eselect/eselect-repository dev-vcs/git
eselect repository add natsume git https://codeberg.org/vicfred/natsume.git
emaint sync -r natsume
```

If natsume is already registered, check its location with `portageq get_repo_path / natsume`. Keep one registration per machine. To switch from the local snapshot, back up its directory outside /var/db/repos and remove only its old repos.conf entry before adding the Git repository. You can retain the existing @natsume set and USE and keyword settings.

## Install

Choose individual packages with the `::natsume` suffix or use the optional set below for all three encoders and FFmpeg. FFmpeg comes from Gentoo. Review the examples before copying them. They enable ~amd64 for three exact versions, the corresponding FFmpeg flags and 10-bit and 12-bit x265.

On a fresh system with directory-based Portage configuration, run as root.

```sh
repo=$(portageq get_repo_path / natsume)
cd "$repo/examples"
install -Dm644 package.accept_keywords /etc/portage/package.accept_keywords/natsume
install -Dm644 package.use /etc/portage/package.use/natsume
install -Dm644 natsume /etc/portage/sets/natsume
emerge -av1 @natsume
```

If either package configuration path is a regular file, merge the matching example lines into it instead. If you already have files named natsume, review the differences first. The set includes FFmpeg for relinking after an x265 ABI change. Follow Portage's preserved-library instructions if prompted. The oneshot option leaves the world file unchanged.

## Verify

As a normal user, run the following with ffmpeg and ffprobe on PATH.

```sh
bash "$(portageq get_repo_path / natsume)/verify.sh"
```

This tests SVT-AV1 at 10-bit 4:2:0, libaom at 10-bit 4:2:2 and x265 at 8-bit 4:2:0, 10-bit 4:2:2 and 12-bit 4:4:4. It checks runtime versions, decoded pixel formats and frame counts.

## Update

Use `emaint sync -r natsume` or your normal `emerge --sync`. Sync updates ebuilds. The optional set and keyword files are local copies and select exact versions. Review changes under examples before adopting new versions. The set applies when invoked, and does not block normal world upgrades.

## Maintenance

Run `pkgcheck scan` from the checkout with a current Gentoo tree. Update the relevant Manifest, examples and version checks together when bumping packages. Report issues on [Codeberg](https://codeberg.org/vicfred/natsume/issues) with the failing command and relevant build log.

Ebuilds adapted from Gentoo under GPL-2. See COPYING. The upstream projects retain their respective licences.
