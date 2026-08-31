# Remove perl from dummy provides to avoid conflicts
# when the image explicitly includes perl and perl-module-* packages
DUMMYPROVIDES_PACKAGES:remove = " \
    perl \
    perl-dev \
    perl-src \
    perl-module-re \
    perl-module-strict \
    perl-module-vars \
    perl-module-text-wrap \
    libxml-parser-perl \
    perl-module-bytes \
    perl-module-carp \
    perl-module-config \
    perl-module-constant \
    perl-module-data-dumper \
    perl-module-errno \
    perl-module-exporter \
    perl-module-file-basename \
    perl-module-file-compare \
    perl-module-file-copy \
    perl-module-file-find \
    perl-module-file-glob \
    perl-module-file-path \
    perl-module-file-stat \
    perl-module-file-temp \
    perl-module-getopt-long \
    perl-module-io-file \
    perl-module-overload \
    perl-module-overloading \
    perl-module-posix \
    perl-module-thread-queue \
    perl-module-threads \
    perl-module-warnings \
    perl-module-warnings-register \
"

DUMMYPROVIDES:remove = " \
    /usr/bin/perl \
    libperl.so.5 \
    libperl.so.5()(64bit) \
"
