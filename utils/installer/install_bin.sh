#!/usr/bin/env bash
set -eo pipefail

INSTALL_PREFIX="${INSTALL_PREFIX:-"$HOME/.local"}"

XDG_DATA_HOME="${XDG_DATA_HOME:-"$HOME/.local/share"}"
XDG_CACHE_HOME="${XDG_CACHE_HOME:-"$HOME/.cache"}"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-"$HOME/.config"}"

NVIM_APPNAME="${NVIM_APPNAME:-lvim}"

LUNARVIM_RUNTIME_DIR="${LUNARVIM_RUNTIME_DIR:-"$XDG_DATA_HOME/lunarvim"}"
LUNARVIM_CONFIG_DIR="${LUNARVIM_CONFIG_DIR:-"$XDG_CONFIG_HOME/$NVIM_APPNAME"}"
LUNARVIM_CACHE_DIR="${LUNARVIM_CACHE_DIR:-"$XDG_CACHE_HOME/$NVIM_APPNAME"}"
LUNARVIM_BASE_DIR="${LUNARVIM_BASE_DIR:-"$LUNARVIM_RUNTIME_DIR/$NVIM_APPNAME"}"

function setup_shim() {
  local src="$LUNARVIM_BASE_DIR/utils/bin/lvim.template"
  local dst="$INSTALL_PREFIX/bin/$NVIM_APPNAME"
  local svim_dst="$INSTALL_PREFIX/bin/svim"

  [ ! -d "$INSTALL_PREFIX/bin" ] && mkdir -p "$INSTALL_PREFIX/bin"

  # remove outdated installation so that `cp` doesn't complain
  rm -f "$dst"

  cp "$src" "$dst"

  sed -e s"#NVIM_APPNAME_VAR#\"${NVIM_APPNAME}\"#"g \
    -e s"#RUNTIME_DIR_VAR#\"${LUNARVIM_RUNTIME_DIR}\"#"g \
    -e s"#CONFIG_DIR_VAR#\"${LUNARVIM_CONFIG_DIR}\"#"g \
    -e s"#CACHE_DIR_VAR#\"${LUNARVIM_CACHE_DIR}\"#"g \
    -e s"#BASE_DIR_VAR#\"${LUNARVIM_BASE_DIR}\"#"g "$src" \
    | tee "$dst" >/dev/null

  chmod u+x "$dst"

  if [ "$NVIM_APPNAME" != "svim" ]; then
    if [ ! -e "$svim_dst" ] && [ ! -L "$svim_dst" ]; then
      ln -s "$NVIM_APPNAME" "$svim_dst"
    elif [ -L "$svim_dst" ] && [ "$(readlink "$svim_dst")" = "$NVIM_APPNAME" ]; then
      :
    else
      echo "[WARN]: Not creating svim alias; $svim_dst already exists."
    fi
  fi
}

setup_shim "$@"

echo "You can start SonarVim by running: $INSTALL_PREFIX/bin/$NVIM_APPNAME"
if [ "$NVIM_APPNAME" != "svim" ] && [ -L "$INSTALL_PREFIX/bin/svim" ]; then
  echo "You can also use the backwards-compatible alias: $INSTALL_PREFIX/bin/svim"
fi
