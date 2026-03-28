# Enable readline support in sqlite - this is needed for better terminal support (eg. keyboard arrow keys)
PACKAGECONFIG:append = " readline"
PACKAGECONFIG:class-native:append = " readline"

