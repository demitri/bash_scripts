
# Append/prepend only when absent, so re-sourcing _init.sh (e.g.
# 'source ~/.bash_profile' after an edit) never grows PATH. Also available
# to path_local.sh.
_bs_path_append()  { case ":$PATH:" in *":$1:"*) ;; *) export PATH="$PATH:$1" ;; esac; }
_bs_path_prepend() { case ":$PATH:" in *":$1:"*) ;; *) export PATH="$1:$PATH" ;; esac; }

_bs_path_append "$HOME/bin"
_bs_path_append "$HOME/.bash_scripts/bin"
_bs_path_append "$HOME/.npm-global/bin"
_bs_path_append "$HOME/.local/bin"

# rust language
_bs_path_append "$HOME/.cargo/bin"

case ":${ACLOCAL_PATH:-}:" in
	*":/usr/local/pkg-config/share/aclocal:"*) ;;
	*) export ACLOCAL_PATH=/usr/local/pkg-config/share/aclocal${ACLOCAL_PATH:+:$ACLOCAL_PATH} ;;
esac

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
			_bs_path_prepend "$dirpath/bin"
		fi
	done
}

_add_local_programs_to_path

# anaconda goes LAST, after /usr/bin, so the Xcode toolchain wins. Tools that
# exist only in anaconda (conda, meson, ...) still resolve; python3/pip3 are
# symlinked into ~/.local/bin, which precedes anaconda on PATH (though not the
# /usr/local/*/bin entries prepended above).
if [ -d /usr/local/anaconda/bin ]; then _bs_path_append /usr/local/anaconda/bin; fi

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
