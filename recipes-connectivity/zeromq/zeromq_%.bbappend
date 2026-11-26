# libzmq's CMake defaults ENABLE_CURVE to OFF, which makes the recipe's libsodium PACKAGECONFIG a no-op
EXTRA_OECMAKE:append = " -DENABLE_CURVE=ON"
PACKAGECONFIG:append = " libsodium"
