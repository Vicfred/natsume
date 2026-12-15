# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2
# Adapted from Gentoo's libaom-3.14.1 for the 3.15.3 release.

EAPI=8

inherit cmake-multilib edo flag-o-matic multiprocessing

DESCRIPTION="Alliance for Open Media AV1 Codec SDK"
HOMEPAGE="https://aomedia.org https://aomedia.googlesource.com/aom/"
# 3.15.2 and 3.15.3 have identical test-data.sha1 and test_data_util.cmake.
TESTDATA_PV="3.15.2"
SRC_URI="
	https://storage.googleapis.com/aom-releases/${P}.tar.gz
	test? ( https://gitlab.com/api/v4/projects/32909921/packages/generic/${PN}/${TESTDATA_PV}/${PN}-${TESTDATA_PV}-testdata.tar.xz )
"

LICENSE="BSD-2"
SLOT="0/3"
KEYWORDS="~amd64"
IUSE="debug doc +examples test
	cpu_flags_x86_mmx cpu_flags_x86_sse cpu_flags_x86_sse2 cpu_flags_x86_sse3
	cpu_flags_x86_ssse3 cpu_flags_x86_sse4_1 cpu_flags_x86_sse4_2
	cpu_flags_x86_avx cpu_flags_x86_avx2 cpu_flags_x86_avx512vl"
RESTRICT="!test? ( test )"

REQUIRED_USE="
	cpu_flags_x86_sse2? ( cpu_flags_x86_mmx )
	cpu_flags_x86_ssse3? ( cpu_flags_x86_sse2 )
"

BDEPEND="
	dev-lang/perl
	dev-lang/yasm
	doc? ( app-text/doxygen )
	test? ( dev-util/gtest-parallel )
"

DOCS=( CHANGELOG LICENSE PATENTS README.md )
PATCHES=(
	"${FILESDIR}/${P}-ftello.patch"
	"${FILESDIR}/${P}-dont-install-static.patch"
)

src_prepare() {
	sed -e "s#/usr/local/share/model/#${EPREFIX}/usr/share/vmaf/model/#g" \
		-i README.md av1/av1_cx_iface.c || die
	cmake_src_prepare
}

multilib_src_configure() {
	append-cppflags $(usex debug '-UNDEBUG' '-DNDEBUG')

	local mycmakeargs=(
		-DENABLE_CCACHE=OFF
		-DENABLE_DOCS=$(multilib_native_usex doc ON OFF)
		# As of 3.15, building the examples alone omits aomenc and aomdec.
		-DENABLE_APPS=$(multilib_native_usex examples ON OFF)
		-DENABLE_EXAMPLES=$(multilib_native_usex examples ON OFF)
		-DENABLE_NASM=OFF
		-DENABLE_TESTS=$(usex test ON OFF)
		-DENABLE_TESTDATA=OFF
		-DENABLE_TOOLS=ON
		-DENABLE_WERROR=OFF
		-DCONFIG_BIG_ENDIAN=0
		-DCONFIG_TUNE_BUTTERAUGLI=0
		-DENABLE_MMX=$(usex cpu_flags_x86_mmx ON OFF)
		-DENABLE_SSE=$(usex cpu_flags_x86_sse ON OFF)
		-DENABLE_SSE2=$(usex cpu_flags_x86_sse2 ON OFF)
		-DENABLE_SSE3=$(usex cpu_flags_x86_sse3 ON OFF)
		-DENABLE_SSSE3=$(usex cpu_flags_x86_ssse3 ON OFF)
		-DENABLE_SSE4_1=$(usex cpu_flags_x86_sse4_1 ON OFF)
		-DENABLE_SSE4_2=$(usex cpu_flags_x86_sse4_2 ON OFF)
		-DENABLE_AVX=$(usex cpu_flags_x86_avx ON OFF)
		-DENABLE_AVX2=$(usex cpu_flags_x86_avx2 ON OFF)
		-DENABLE_AVX512=$(usex cpu_flags_x86_avx512vl ON OFF)
	)

	# Keep Gentoo's workaround for 32-bit builds (bug 816027).
	if ! multilib_is_native_abi && use amd64; then
		mycmakeargs+=( -DENABLE_SSE3=ON -DENABLE_SSSE3=ON )
	fi

	cmake_src_configure
}

multilib_src_test() {
	local -x LIBAOM_TEST_DATA_PATH="${WORKDIR}/${PN}-${TESTDATA_PV}-testdata"
	edo gtest-parallel --workers "$(get_makeopts_jobs)" "${BUILD_DIR}"/test_libaom
}

multilib_src_install() {
	if multilib_is_native_abi && use doc; then
		local HTML_DOCS=( "${BUILD_DIR}"/docs/html/. )
	fi
	cmake_src_install
}
