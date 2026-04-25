# SPDX-FileCopyrightText: 2021-22 Samuel Tyler <samuel@samuelt.me>
# SPDX-FileCopyrightText: 2022 Andrius Štikonas <andrius@stikonas.eu>
# SPDX-FileCopyrightText: 2024 Gábor Stefanik <netrolller.3d@gmail.com>
#
# SPDX-License-Identifier: GPL-3.0-or-later

dirname=linux-4.14.336
extract='
    --exclude=linux-4.14.336/Documentation/*
    --exclude=linux-4.14.336/arch/alpha/*
    --exclude=linux-4.14.336/arch/arc/*
    --exclude=linux-4.14.336/arch/arm/*
    --exclude=linux-4.14.336/arch/arm64/*
    --exclude=linux-4.14.336/arch/blackfin/*
    --exclude=linux-4.14.336/arch/c6x/*
    --exclude=linux-4.14.336/arch/cris/*
    --exclude=linux-4.14.336/arch/frv/*
    --exclude=linux-4.14.336/arch/h8300/*
    --exclude=linux-4.14.336/arch/hexagon/*
    --exclude=linux-4.14.336/arch/ia64/*
    --exclude=linux-4.14.336/arch/m32r/*
    --exclude=linux-4.14.336/arch/m68k/*
    --exclude=linux-4.14.336/arch/metag/*
    --exclude=linux-4.14.336/arch/microblaze/*
    --exclude=linux-4.14.336/arch/mips/*
    --exclude=linux-4.14.336/arch/mn10300/*
    --exclude=linux-4.14.336/arch/nios2/*
    --exclude=linux-4.14.336/arch/openrisc/*
    --exclude=linux-4.14.336/arch/parisc/*
    --exclude=linux-4.14.336/arch/powerpc/*
    --exclude=linux-4.14.336/arch/riscv/*
    --exclude=linux-4.14.336/arch/s390/*
    --exclude=linux-4.14.336/arch/score/*
    --exclude=linux-4.14.336/arch/sh/*
    --exclude=linux-4.14.336/arch/sparc/*
    --exclude=linux-4.14.336/arch/tile/*
    --exclude=linux-4.14.336/arch/unicore32/*
    --exclude=linux-4.14.336/arch/xtensa/*
    --exclude=linux-4.14.336/drivers/gpu/drm/*
    --exclude=linux-4.14.336/drivers/infiniband/*
    --exclude=linux-4.14.336/drivers/media/*
    --exclude=linux-4.14.336/drivers/net/wireless/*
    --exclude=linux-4.14.336/drivers/staging/*
    --exclude=linux-4.14.336/sound/*
'

src_unpack() {
    mkdir "linux-4.14.336"
    default || true # Predictable link errors - not a problem
    disk-space
    rm "${DISTFILES}/linux-4.14.336.tar.xz"
    disk-space
}

generate_autoconf_h() {
    # generate include/linux/autoconf.h -- we do not have gperf rn to do it the normal way
    mkdir -p include/generated
    # Transform each of the CONFIG_* options that are =y into header
    grep -E '=y$' .config | sed 's/=y$/ 1/' | sed 's/^/#define /' >> include/generated/autoconf.h
    # Transform each of the CONFIG_* options that are unset into headers
    grep -E ' is not set$' .config | sed 's/ is not set$//' | sed 's/#/#undef/' >> include/generated/autoconf.h
    # Transform each of the non-boolean options into headers
    grep -E '=.*$' .config | grep -v -E '=y$' | sed 's/=/ /' | sed 's/^/#define /' >> include/generated/autoconf.h
}

src_prepare() {
    default

    disk-space
    mv config .config
    mkdir -p include/config
    cp .config include/config/auto.conf

    generate_autoconf_h

    # Remove shipped files
    find . -name "*_shipped*" -delete
    disk-space
}

src_compile() {
    disk-space
    cp .config include/config/auto.conf
    rm include/generated/autoconf.h
    generate_autoconf_h
    disk-space

    # Allow use of patched initramfs_list.sh (which is required anyway)
    make "${MAKEJOBS}" ARCH=i386 prepare
    disk-space

    # Build just the vmlinux, because a full build will not fit our ramdisk
    PATH="${PWD}/usr:${PATH}" make "${MAKEJOBS}" ARCH=i386 vmlinux
    disk-space

    # Clear up more space
    find . -name '*.o' -not -path './drivers/firmware/efi/libstub/*' -delete
    disk-space

    # Now that we have space, build bzImage, taking care not to rebuild what we've just deleted
    PATH="${PWD}/usr:${PATH}" make "${MAKEJOBS}" ARCH=i386 -o vmlinux bzImage
    disk-space

    # Clear up one more time
    find . -name '*.o' -delete
    rm vmlinux
    disk-space
}

src_install() {
    install -D -m 644 arch/i386/boot/bzImage "${DESTDIR}/boot/vmlinuz"
    install -D -m 755 usr/gen_init_cpio "${DESTDIR}${PREFIX}/bin/gen_init_cpio"
    install -D -m 755 scripts/gen_initramfs_list.sh "${DESTDIR}${PREFIX}/bin/gen_initramfs_list.sh"
}
