# udev/Makefile.in installs every rules file with `install -D` into the same directory, so a parallel install races on 
# creating it and all but one caller fails.
PARALLEL_MAKEINST = ""
