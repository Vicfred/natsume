# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2
# Adapted from media-libs/x265-4.3 for x265 4.4 on amd64.

EAPI=8

inherit cmake-multilib edo flag-o-matic multibuild

DESCRIPTION="Library and command-line encoder for H.265/HEVC video"
HOMEPAGE="https://www.x265.org/ https://github.com/Multicorewareinc/x265"
SRC_URI="https://github.com/Multicorewareinc/x265/releases/download/${PV}/${PN}_${PV}.tar.gz"
S="${WORKDIR}/${PN}_${PV}/source"

LICENSE="GPL-2"
# The subslot is the shared library's X265_BUILD number.
SLOT="0/224"
KEYWORDS="~amd64"
IUSE="+10bit +12bit cet numa test vmaf"
RESTRICT="!test? ( test )"

RDEPEND="
	numa? ( >=sys-process/numactl-2.0.10-r1[${MULTILIB_USEDEP}] )
	vmaf? ( media-libs/libvmaf[${MULTILIB_USEDEP}] )
"
DEPEND="${RDEPEND}"
BDEPEND="abi_x86_64? ( >=dev-lang/nasm-2.13 )"

pkg_setup() {
	# Build each requested depth independently, including 10bit without 12bit.
	variants=(
		$(usev 10bit main10)
		$(usev 12bit main12)
	)
}

src_prepare() {
	cmake_src_prepare
	grep -Fxq "set(X265_BUILD ${SLOT#*/})" CMakeLists.txt ||
		die "x265 ABI and ebuild subslot differ"

	# Upstream links libvmaf to the static target only.
	if use vmaf; then
		sed -i '/target_link_libraries(x265-shared ${PLATFORM_LIBS})/a\    target_link_libraries(x265-shared ${VMAF})' \
			CMakeLists.txt || die
	fi
	sed -i "s#/usr/local/share/model/#${EPREFIX}/usr/share/vmaf/model/#g" x265.h || die
}

x265_variant_src_configure() {
	local mycmakeargs=(
		"${mycmakeargs[@]}"
		-DHIGH_BIT_DEPTH=ON
		-DEXPORT_C_API=OFF
		-DENABLE_SHARED=OFF
		-DENABLE_CLI=OFF
		-DENABLE_TESTS=OFF
	)
	case ${MULTIBUILD_VARIANT} in
		main10) mycmakeargs+=( -DENABLE_HDR10_PLUS=ON ) ;;
		main12) mycmakeargs+=( -DMAIN12=ON ) ;;
		*) die "Unexpected variant: ${MULTIBUILD_VARIANT}" ;;
	esac
	cmake_src_configure
}

multilib_src_configure() {
	# Avoid cross-depth ODR violations with LTO (Gentoo bug 875854).
	filter-lto

	# Pass numeric values because x265_config.h is generated before the
	# corresponding CMake options are normalised to 0 or 1.
	local mycmakeargs=(
		-DENABLE_PIC=ON
		-DENABLE_LIBNUMA=$(usex numa ON OFF)
		-DENABLE_LIBVMAF=$(usex vmaf ON OFF)
		-DENABLE_ALPHA=1
		-DENABLE_MULTIVIEW=1
		-DENABLE_SCC_EXT=1
		-DENABLE_SVT_HEVC=OFF
		-DENABLE_MLCTUPRED=OFF
		-DENABLE_VTUNE=OFF
		-DGIT_ARCHETYPE=1
		-DLIB_INSTALL_DIR="$(get_libdir)"
	)

	if [[ ${ABI} == amd64 ]]; then
		mycmakeargs+=(
			-DENABLE_ASSEMBLY=ON
			-DENABLE_CET=$(usex cet ON OFF)
		)
	else
		# The 32-bit assembly is not position independent.
		mycmakeargs+=( -DENABLE_ASSEMBLY=OFF )
	fi

	# Build private archives under the same ABI and flags as the public
	# 8-bit library. Only the public library and native CLI are installed.
	local MULTIBUILD_VARIANTS=( "${variants[@]}" )
	if (( ${#MULTIBUILD_VARIANTS[@]} )); then
		multibuild_foreach_variant x265_variant_src_configure
		local v extra_libs=""
		for v in "${MULTIBUILD_VARIANTS[@]}"; do
			extra_libs+="${BUILD_DIR}-${v}/libx265.a;"
		done
		mycmakeargs+=(
			-DEXTRA_LIB="${extra_libs%;}"
			-DLINKED_10BIT=$(usex 10bit ON OFF)
			-DLINKED_12BIT=$(usex 12bit ON OFF)
		)
	fi

	mycmakeargs+=( -DENABLE_SHARED=ON )
	# The test executables require the public C API from the final build.
	if [[ ${ABI} == amd64 ]]; then
		mycmakeargs+=( -DENABLE_TESTS=$(usex test ON OFF) )
	fi
	if ! multilib_is_native_abi; then
		mycmakeargs+=( -DENABLE_CLI=OFF )
	fi
	cmake_src_configure
}

multilib_src_compile() {
	local MULTIBUILD_VARIANTS=( "${variants[@]}" )
	if (( ${#MULTIBUILD_VARIANTS[@]} )); then
		multibuild_foreach_variant cmake_src_compile
	fi
	cmake_src_compile
}

multilib_src_test() {
	[[ ${ABI} == amd64 ]] || return 0
	edo "${BUILD_DIR}/test/TestBench" --nobench

	# Three 8-bit 128x128 I422 frames. With VMAF the CLI requires raw
	# YUV input and a reconstruction file, even without CSV logging.
	local -x LD_LIBRARY_PATH="${BUILD_DIR}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
	edo dd if=/dev/zero of="${T}/x265-input.yuv" bs=32768 count=3 status=none
	local depth
	for depth in 8 $(usev 10bit 10) $(usev 12bit 12); do
		edo "${BUILD_DIR}/x265" --input "${T}/x265-input.yuv" --input-res 128x128 \
			--recon "${T}/x265-recon-${depth}.yuv" \
			--input-csp i422 --fps 25 --frames 3 --output-depth "${depth}" \
			--preset ultrafast --pools none --no-progress --log-level error \
			--output "${T}/x265-${depth}.hevc"
		[[ -s ${T}/x265-${depth}.hevc ]] || die "Empty ${depth}-bit stream"
	done
}

multilib_src_install_all() {
	# The 8-bit archive alone lacks the other requested bit depths.
	find "${ED}" -name 'libx265.a' -delete || die
	dodoc ../readme.rst ../doc/reST/*.rst
}
