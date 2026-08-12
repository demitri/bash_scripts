
export PATH=${PATH}:${HOME}/bin
export PATH=${PATH}:${HOME}/.bash_scripts/bin
export PATH=${PATH}:${HOME}/.npm-global/bin
export PATH=${PATH}:${HOME}/.local/bin

# rust language
export PATH=${PATH}:${HOME}/.cargo/bin

export ACLOCAL_PATH=/usr/local/pkg-config/share/aclocal:$ACLOCAL_PATH

_add_local_programs_to_path()
{
	# add to $PATH programs installed in /usr/local/*/bin
	#
	for dirpath in /usr/local/*
	do
		# skip soft links - optionally could ONLY use soft linked directories
		[ -L "$dirpath" ] && continue

		dirname=${dirpath##*/}

		# skip anaconda2
		[ "$dirname" = "anaconda2" ] && continue

		# skip anaconda: it is appended at the very END of PATH below, after
		# /usr/bin. anaconda/bin carries its own ld, ar, as, nm, strip, ranlib,
		# libtool, lipo, otool, install_name_tool and codesign_allocate; from
		# anywhere in this block it would sit ahead of /usr/bin and shadow the
		# Xcode toolchain. Its ld is arm64-apple-darwin20.0.0-ld (macOS 11).
		[ "$dirname" = "anaconda" ] && continue

		# skip GCC
		[ "$dirname" = "gcc-9.1" ] && continue

		# skip gfortran (which contains a gcc)
		[ "$dirname" = "gfortran" ] && continue

		if [ -d "$dirpath/bin" ] ; then
			export PATH=$dirpath/bin:${PATH}
		fi
	done
}

_add_local_programs_to_path

# anaconda goes LAST, after /usr/bin, so the Xcode toolchain wins. Tools that
# exist only in anaconda (conda, meson, ...) still resolve; python3/pip3 are
# symlinked into ~/.local/bin, which is first on PATH.
[ -d /usr/local/anaconda/bin ] && export PATH="${PATH}:/usr/local/anaconda/bin"

# TODO: http://www.cyberciti.biz/faq/bash-for-loop/

# LD_LIBRARY_PATH
# ---------------
#export LD_LIBRARY_PATH=/usr/local/anaconda/lib/

# DYLD_LIBRARY_PATH
# -----------------
#export DYLD_LIBRARY_PATH='/usr/local/anaconda/lib'

# $PYTHONPATH
# -----------
export PYTHONSTARTUP=$HOME/.pythonstartup
# project source trees belong in path_local.sh, e.g.:
#export PYTHONPATH=$PYTHONPATH:$GH/some_project/source
