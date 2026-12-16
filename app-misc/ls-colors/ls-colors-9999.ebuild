# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit git-r3

DESCRIPTION="A collection of LS_COLORS definitions"
HOMEPAGE="https://github.com/Vicfred/LS_COLORS"
EGIT_REPO_URI="https://github.com/Vicfred/LS_COLORS.git"

LICENSE="Artistic"
SLOT="0"

RDEPEND="sys-apps/coreutils"

src_install() {
	insinto /usr/share/ls-colors
	doins LS_COLORS
}
