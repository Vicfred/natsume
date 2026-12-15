#!/bin/bash
# Verify the encoder libraries used at run time and decode both tiny clips.
set -eu
export LC_ALL=C AV_LOG_FORCE_NOCOLOR=1

tmp=$(mktemp -d)
trap 'rm -f -- "$tmp/sample.ivf"; rmdir -- "$tmp"' EXIT

check_encoder() {
	local encoder=$1 version=$2 format=$3 log result
	shift 3
	if ! log=$(ffmpeg -hide_banner -nostdin -nostats -loglevel info -y \
		-f lavfi -i "testsrc2=s=256x144:r=30,format=$format" \
		-frames:v 6 -c:v "$encoder" "$@" -f ivf "$tmp/sample.ivf" 2>&1); then
		printf '%s\n' "$log" >&2
		return 1
	fi
	if [[ $log != *"v$version"* ]]; then
		printf '%s\nExpected %s v%s in the encoder log.\n' "$log" "$encoder" "$version" >&2
		return 1
	fi

	result=$(ffprobe -v error -select_streams v:0 -count_frames \
		-show_entries stream=pix_fmt,nb_read_frames -of csv=p=0 "$tmp/sample.ivf")
	if [[ $result != "$format,6" ]]; then
		printf '%s returned %s. Expected %s,6.\n' "$encoder" "$result" "$format" >&2
		return 1
	fi
	printf 'OK  %-10s  v%-7s  %s  6 frames decoded\n' "$encoder" "$version" "$format"
}

check_encoder libsvtav1 4.3.1 yuv420p10le -crf 26 -preset 5
check_encoder libaom-av1 3.15.3 yuv422p10le -b:v 0 -crf 22 -cpu-used 3
