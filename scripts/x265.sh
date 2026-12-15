#!/bin/bash
# Check the library that FFmpeg actually loads and the decoded output format.
set -eu
export LC_ALL=C AV_LOG_FORCE_NOCOLOR=1

tmp=$(mktemp -d)
trap 'rm -f -- "$tmp/check.hevc"; rmdir -- "$tmp"' EXIT

check_format() {
	local fmt=$1 log summary
	if ! log=$(ffmpeg -hide_banner -nostdin -nostats -loglevel info -y \
		-f lavfi -i "testsrc2=s=256x144:r=30,format=$fmt" -frames:v 12 \
		-c:v libx265 -preset slow -crf 21 -pix_fmt "$fmt" \
		-x265-params 'pools=none:frame-threads=2:log-level=info' \
		-f hevc "$tmp/check.hevc" 2>&1); then
		printf '%s\n' "$log" >&2
		return 1
	fi
	if ! grep -Eq 'HEVC encoder version (v)?4[.]4([^0-9]|$)' <<< "$log"; then
		printf '%s\nExpected x265 4.4 in the encoder log.\n' "$log" >&2
		return 1
	fi
	summary=$(ffprobe -v error -select_streams v:0 -count_frames \
		-show_entries stream=codec_name,pix_fmt,nb_read_frames \
		-of csv=p=0 "$tmp/check.hevc")
	if [[ $summary != "hevc,$fmt,12" ]]; then
		printf 'Decoded %s. Expected hevc,%s,12.\n' "$summary" "$fmt" >&2
		return 1
	fi
	printf 'OK  x265 4.4  %-12s  12 frames decoded\n' "$fmt"
}

check_format yuv420p
check_format yuv422p10le
if [[ ${1:-} == --12bit ]]; then
	check_format yuv444p12le
fi
