# libharu reports errors through a user-supplied callback. Our PDF export handler is C++ and may throw, so the C
# library must be built with -fexceptions for that exception to unwind through libharu's frames; without it the
# throw hits std::terminate instead. Upstream defaults this option to NO.
EXTRA_OECMAKE:append = " -DLIBHPDF_ENABLE_EXCEPTIONS=ON"
