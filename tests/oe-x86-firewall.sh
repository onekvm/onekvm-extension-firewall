#!/usr/bin/env bash
# The image includes firewall. Exercise the new package without removing it.
set -euo pipefail
# shellcheck source=/dev/null
source "$ONEKVM_DISTRO_DIR/scripts/x86/qemu-lib.sh"
MACHINE=onekvm-qemux86-64
export MACHINE DEPLOY_DIR="$DEPLOY_DIR_IMAGE"
prefix=$DEPLOY_DIR_IMAGE/onekvm-image-$MACHINE.rootfs
mkdir -p "$ONEKVM_TEST_RESULTS_DIR"
results_dir=$(mktemp -d "$ONEKVM_TEST_RESULTS_DIR/firewall-XXXXXX")
disk=$results_dir/test.qcow2
cleanup() {
    cleanup_test
    rm -f -- "$disk" "$results_dir/data.tar"
}
trap cleanup EXIT

shopt -s nullglob
packages=("$KAS_BUILD_DIR"/tmp/deploy/ipk/*/onekvm-extension-firewall_*.ipk)
[[ ${#packages[@]} == 1 ]]
member=$(ar t "${packages[0]}" | grep '^data\.tar\.')
ar p "${packages[0]}" "$member" >"$results_dir/data.tar"
tar -xOf "$results_dir/data.tar" --wildcards '*/bin/onekvm-firewall' >"$results_dir/health.sh"
test -s "$results_dir/health.sh"
prepare_test_image "$prefix.wic.qcow2" "$disk"
start_qemu "$disk" "$prefix.qemuboot.conf" "$results_dir/qemu.log"
wait_for_healthy_slot '' 900
guest 'onekvm-extension validate firewall'
guest 'sh -s -- --health' <"$results_dir/health.sh"
echo 'result=PASS' >"$results_dir/summary.txt"
