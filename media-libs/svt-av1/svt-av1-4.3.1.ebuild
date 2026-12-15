# Copyright 2020-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2
# Adapted from Gentoo's svt-av1-4.1.0 for the 4.3.1 GitHub release.

EAPI=8

inherit cmake-multilib edo flag-o-matic multiprocessing toolchain-funcs

DESCRIPTION="Scalable Video Technology for AV1 (SVT-AV1 Encoder)"
HOMEPAGE="https://github.com/AOMediaCodec/SVT-AV1"
PROFILING_VIDEO="stefan_sif.y4m"
SRC_URI="
	https://github.com/AOMediaCodec/SVT-AV1/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	pgo? ( https://media.xiph.org/video/derf/y4m/${PROFILING_VIDEO} -> ${PN}-${PROFILING_VIDEO} )
"
S="${WORKDIR}/SVT-AV1-${PV}"

LICENSE="BSD-2 Clear-BSD Apache-2.0 BSD ISC LGPL-2.1+ MIT"
SLOT="0/4"
KEYWORDS="~amd64"
IUSE="cpu_flags_x86_avx512vl debug pgo test tools"
RESTRICT="!test? ( test )"

BDEPEND="
	amd64? ( >=dev-lang/nasm-2.14 )
	test? ( dev-util/gtest-parallel )
"

DOCS=( CHANGELOG.md LICENSE.md LICENSE-BSD2.md PATENTS.md README.md )
PATCHES=( "${FILESDIR}/${P}-fortify.patch" )

src_prepare() {
	cmake_src_prepare

	# Keep the offline unit suite. The API and end-to-end suites fetch data.
	sed -e '/^install(TARGETS SvtAv1UnitTests /d' -i test/CMakeLists.txt || die
	cmake_run_in test cmake_comment_add_subdirectory api_test
	cmake_run_in test cmake_comment_add_subdirectory e2e_test
}

multilib_src_configure() {
	# Gentoo clears CMake's release flags. SVT enables allocation tracking
	# and its debug code paths unless NDEBUG is defined.
	append-cppflags $(usex debug '-UNDEBUG' '-DNDEBUG')

	local build_apps=OFF
	if multilib_is_native_abi && { use tools || use pgo; }; then
		build_apps=ON
	fi

	local mycmakeargs=(
		-DBUILD_TESTING=$(multilib_native_usex test)
		-DBUILD_APPS=${build_apps}
		-DCMAKE_OUTPUT_DIRECTORY="${BUILD_DIR}"
		-DENABLE_AVX512=$(usex cpu_flags_x86_avx512vl)
		-DSVT_AV1_PGO=$(multilib_native_usex pgo)
		-DCOVERAGE=OFF
		-DNATIVE=OFF
		-DSVT_AV1_LTO=OFF
	)
	cmake_src_configure
}

multilib_src_compile() {
	if multilib_is_native_abi && use pgo; then
		# Pre-seed the trainer so CMake never needs network access.
		mkdir -p objective-1-fast || die
		cp "${DISTDIR}/${PN}-${PROFILING_VIDEO}" "objective-1-fast/${PROFILING_VIDEO}" || die
		edo cmake "${BUILD_DIR}" -DSVT_INTERNAL_PGO_GENERATE=ON -DSVT_INTERNAL_PGO_USE=OFF
		cmake_build SvtAv1EncApp
		cmake_build PGOGenerateProfile
		if tc-is-clang; then
			edo llvm-profdata merge --sparse=true *.profraw -o default.profdata
		fi
		edo cmake "${BUILD_DIR}" -DSVT_INTERNAL_PGO_GENERATE=OFF -DSVT_INTERNAL_PGO_USE=ON
	fi
	cmake_src_compile
}

multilib_src_test() {
	if multilib_is_native_abi; then
		edo gtest-parallel --workers "$(get_makeopts_jobs)" "${BUILD_DIR}"/SvtAv1UnitTests
	fi
}

multilib_src_install() {
	cmake_src_install
	# Training requires the executable even when only the library was requested.
	if multilib_is_native_abi && use pgo && use !tools; then
		rm "${ED}/usr/bin/SvtAv1EncApp" || die
	fi
}
