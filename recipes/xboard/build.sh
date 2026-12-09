PKG_CODE="SSTxbrd"
VERSION="4.9.1"
URL="https://ftpmirror.gnu.org/gnu/xboard/xboard-${VERSION}.tar.gz"
SHA256="2b2e53e8428ad9b6e8dc8a55b3a5183381911a4dae2c0072fa96296bbb1970d6"

build_xboard() {
    banner "Building: xboard ${VERSION}"
    local staging_destination="${STAGING}/xboard"
    local source_directory="${WORK}/xboard-${VERSION}"
    rm -rf "$staging_destination" "${source_directory}"

    ensure_deps xboard

    download "${URL}" "${SOURCES}/xboard-${VERSION}.tar.gz"
    verify_sha256 "${SOURCES}/xboard-${VERSION}.tar.gz" "${SHA256}"
    cd "$WORK" && tar xf "${SOURCES}/xboard-${VERSION}.tar.gz"

    # xboard's configure.ac calls AC_CHECK_HEADER([X11/Xaw/Dialog.h]) with no
    # prerequisites, so autoconf emits ac_fn_c_check_header_mongrel using only
    # $ac_includes_default. Xaw headers require <X11/Intrinsic.h> to be pulled
    # in first (for _XFUNCPROTOBEGIN, WidgetClass, etc.), so the usability
    # compile fails and the header is reported absent even though it's on
    # disk. Rewrite the single generated call to use the compile-only helper
    # with an explicit Intrinsic.h prerequisite.
    sed -i 's|ac_fn_c_check_header_mongrel "$LINENO" "X11/Xaw/Dialog.h" "ac_cv_header_X11_Xaw_Dialog_h" "$ac_includes_default"|ac_fn_c_check_header_compile "$LINENO" "X11/Xaw/Dialog.h" "ac_cv_header_X11_Xaw_Dialog_h" "$ac_includes_default\n#include <X11/Intrinsic.h>"|' \
        "${source_directory}/configure"

    # texi2man opens included files relative to its working directory.
    # Keep the output in the build tree and run the helper from the source.
    sed -i 's|$(srcdir)/texi2man $(srcdir)/xboard.texi|(cd "$(srcdir)" \&\& ./texi2man xboard.texi)|' \
        "${source_directory}/Makefile.in" || return 1

    # XBoard 4.9.1 uses shared tentative definitions from its headers.
    # Retain the common-symbol semantics it was built with.
    # Solaris Xaw predates the XA_UTF8_STRING convenience macro.
    sed -i 's/XA_UTF8_STRING(xDisplay)/XInternAtom(xDisplay, "UTF8_STRING", False)/g' \
        "${source_directory}/xaw/xboard.c" || return 1

    # The SVR4 package declares GNU Chess as its engine dependency.
    sed -i -e 's/^-firstChessProgram fairymax$/-firstChessProgram gnuchessx/' \
        -e 's/^-firstChessProgramNames {fairymax$/-firstChessProgramNames {gnuchessx/' \
        -e 's/"GNU Chess" -fcp gnuchess$/"GNU Chess" -fcp gnuchessx/' \
        "${source_directory}/xboard.conf" || return 1

    std_cross_build xboard "${source_directory}" "$staging_destination" \
        --with-Xaw \
        --without-gtk \
        --without-Xaw3d \
        CFLAGS="${COMMON_CFLAGS} ${COMMON_CPPFLAGS} ${COMMON_X11_CFLAGS} -fcommon" \
        LDFLAGS="${COMMON_LDFLAGS} ${COMMON_X11_LDFLAGS}"

    pkg_staging "${PKG_CODE}" "${VERSION}" "${staging_destination}" "${PACKAGES_DIR}/xboard"
}
