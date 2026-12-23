{ pkgs, ... }:
let
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
in
{
  imports = [ ./scripts.nix ];
  xdg.configFile."lf/icons".source = ./icons;
  xdg.configFile."lf/colors".source = ./colors;

  home.packages = with pkgs; [
    poppler-utils # for pdftoppm
    ghostscript
    file
    pistol
    bat
    ffmpegthumbnailer
    openssl
    trash-cli
  ];

  programs.zsh = {
    shellAliases = {
      lf = "lfcd";
    };
    initContent = "source lfcd.sh"; # check ./scripts.nix for more deets
  };

  programs.lf = {
    enable = true;
    settings = {
      ifs = "\\n";
      icons = true;
      preview = true;
      hidden = true;
    };

    commands = {
      open = ''
        ''${{
        	case $(file --mime-type "$(readlink -f $f)" -b) in
        		text/*|application/json|inode/x-empty) $EDITOR $fx ;;
        		image/svg+xml) display -- $f ;;
        		image/*)
              ${
                if isDarwin then
                  ''
                    open "$f"
                  ''
                else
                  ''
                    rotdir $f | grep -i "\.\(png\|jpg\|jpeg\|gif\|webp\|tif\|ico\)\(_large\)*$" |
                      setsid -f ${pkgs.imv}/bin/imv 2>/dev/null |
                      while read -r file; do
                        [ -z "$file" ] && continue
                        lf -remote "send select \"$file\""
                        lf -remote "send toggle"
                      done &
                  ''
              }
              ;;

        		audio/* | application/octet-stream) mpv --audio-display=no $fx ;;
        		video/*) setsid -f ${if isDarwin then "iina" else "mpv"} $fx -quiet >/dev/null 2>&1 ;;
        		application/pdf|application/epub*) setsid -f ${
            if isDarwin then "sioyek --new-instance" else "zathura"
          } $fx >/dev/null 2>&1 ;;
        		application/vnd*) setsid -f libreoffice $fx >/dev/null 2>&1 ;;
        		application/javascript) $EDITOR $fx ;;
        		*) for f in $fx; do setsid $OPENER $f > /dev/null 2> /dev/null & done ;;
        	esac
        }}'';
      delete = ''
        ''${{
        	clear;

        	OTP=$(echo $RANDOM)

        	tput sgr0; tput bold setaf 1
        	printf "$fx\n"

        	tput sgr0; tput bold setaf 3
        	printf "Enter OTP"
        	tput sgr0; tput bold setaf 4
        	printf " [$OTP] "
        	tput sgr0; tput bold setaf 3
        	printf "to Permanently delete file(s): "
        	tput sgr0; tput bold setaf 4

        	read ans
        	[[ "$ans" == "$OTP" ]] && rm -rf -- $fx
        }}'';
      mk = ''
        ''${{
        	input="$1"

        	# make fullpath relative to current directory
        	fullpath="$PWD/$input"

        	case "$input" in
        		*/)
        			# if it ends with a slash. create directory
        			mkdir -p "$fullpath" ;;
        		*)
        			mkdir -p "$(dirname "$fullpath")"
        			touch "$fullpath" ;;
        	esac
        }}
      '';
      touch = ''$touch "$(echo $* | tr ' ' '\ '| tr ' ' '_')"'';
      trash = ''%trash-put $fx && notify-send "Trash-Put" "File(s) moved to trash \n$fx\n"'';
      bulkrename = ''
        ''${{
        	${pkgs.vimv}/bin/vimv -- $(basename -a -- $fx)

        	lf -remote "send $id load"
        	lf -remote "send $id unselect"
        }}
      '';
      spawn_terminal = ''
        ''${{
        	setsid -f kitty --directory $(pwd) 2>/dev/null
        }}
      '';
      remove_exec = ''
        ''${{
        	chmod -x $fx # removes executable permission from file
        }}
      '';
      add_exec = ''
        ''${{
        	chmod +x $fx
        }}
      '';
      set_wallpaper = ''
        ''${{
        # set wallpaper with swaybg
        case $(file --mime-type $f | cut -d ':' -f2 | xargs) in
        	image/*)
        		image_path=$(printf "%s" $f)
        		sed -i "2s|\".*\"|\"$image_path\"|g" "$HOME/.config/swaybg/swaybg" && setsid -f swaybg -i "$f" -m fill 2>/dev/null
        		;;
        	*) notify-send --urgency=critical --expire-time=5000 "ERROR: invalid file type/format" "\n<b>hint:</b> remove semi-colon \":\" from filename if its a valid image" ;;
        esac
        }}
      '';
      fzf_find_file = ''
        ''${{
        selected="$(rg --files * | fzf)"
        lf -remote "send $id select \"$selected\""
        }}
      '';
    };

    keybindings = {
      D = "delete";
      i = "$bat --paging=always --style=full \"$f\""; # scrollable full view of the current file (q to quit)
      "<c-n>" = "push :mk<space>";
      "<f-2>" = "spawn_terminal";
      "<a-x>" = "add_exec";
      "<a-X>" = "remove_exec";
      "<a-f>f" = "fzf_find_file";
      W = "set_wallpaper";
      R = "bulkrename";
      a = "push :touch<space>";
      T = "trash";
      # Y = "$printf %s $fx | wl-copy"; # copies absolute path to clipboard
      # B = "$base64 -w 0 $f | wl-copy"; # copies base64 of a file to clipboard

      Y = "$sh -c 'printf \"%s\" \"$1\" | ${if isDarwin then "pbcopy" else "wl-copy"}' sh $fx";
      B = "$sh -c 'openssl base64 -A -in \"$1\" | ${if isDarwin then "pbcopy" else "wl-copy"}' sh $f";

    };

    cmdKeybindings = {
      "<c-left>" = "cmd-word-back";
      "<c-right>" = "cmd-word";
      "<up>" = "cmd-history-prev";
      "<down>" = "cmd-history-next";
    };

    extraConfig =
      let
        previewer = pkgs.writeShellScript "previewer.sh" ''
          file=$1
          w=$2
          h=$3
          x=$4
          y=$5
          filetype="$(file -Lb --mime-type "$file")"

          # zellij can't forward kitty's shared-memory images, so send the data directly there
          mode=memory
          [ -n "$ZELLIJ" ] && mode=stream

          image() {
          	if [[ "$filetype" =~ ^video ]]; then
          	    # vidthumb is from here:
          	    # https://raw.githubusercontent.com/duganchen/kitty-pistol-previewer/main/vidthumb
          		# kitty +kitten icat --silent --stdin no --transfer-mode file --place "''${w}x''${h}@''${x}x''${y}" "$(vidthumb "$file")" < /dev/null > /dev/tty
          		kitten icat --stdin no --transfer-mode $mode --place "''${w}x''${h}@''${x}x''${y}" "$(vidthumb "$file")" < /dev/null > /dev/tty
          	    exit 1
          	else
          		# kitty +kitten icat --silent --stdin no --transfer-mode file --place "''${w}x''${h}@''${x}x''${y}" "$file" < /dev/null > /dev/tty
          		kitten icat --stdin no --transfer-mode $mode --place "''${w}x''${h}@''${x}x''${y}" "$file" < /dev/null > /dev/tty
          		exit 1
          	fi
          }

          get_cache_path() {
          	echo "''${XDG_CACHE_HOME:-$HOME/.cache}/lf/thumb.$(${pkgs.coreutils}/bin/stat --printf '%n\0%i\0%F\0%s\0%W\0%Y' -- "$(${pkgs.coreutils}/bin/readlink -f "$1")" | ${pkgs.coreutils}/bin/sha256sum | cut -d' ' -f1)"
          }

          CACHE=$(get_cache_path "$1")

          case "$(file --dereference --brief --mime-type -- "$1")" in
          image/*) 
          	image "$1"
          	;;
          video/* )
          	[ ! -f "$CACHE" ] && ffmpegthumbnailer -i "$1" -o "$CACHE" -s 0
          		image "$CACHE";;
          */pdf)
          	[ ! -f "$CACHE.jpg" ] && pdftoppm -jpeg -f 1 -singlefile "$1" "$CACHE"
          		image "$CACHE.jpg"
          	;;
          */epub+zip|*/mobi*)
              ${
                if isDarwin then
                  ''
                    open "$1"
                  ''
                else
                  ''
                    [ ! -f "$CACHE.jpg" ] &&
                      ${pkgs.gnome-epub-thumbnailer}/bin/gnome-epub-thumbnailer "$1" "$CACHE.jpg"
                    image "$CACHE.jpg"
                  ''
              }
              ;;
          application/javascript|application/json|text/*)
          	# "File: ~/full/path" header + grid borders; $HOME shown as ~
          	case "$1" in
          	  "$HOME"/*) name="~''${1#"$HOME"}" ;;
          	  *) name="$1" ;;
          	esac
          	bat --color=always --decorations=always --style=header-filename,grid,numbers --paging=never \
          	  --terminal-width="$w" --file-name "$name" "$1"
          	;;
          *)
          	pistol "$1"
          esac'';
        # cleaner = pkgs.writeShellScript "cleaner.sh" "kitty +kitten icat --clear --stdin no --silent --transfer-mode file < /dev/null > /dev/tty";
        cleaner = pkgs.writeShellScript "cleaner.sh" "exec kitten icat --clear --stdin no --silent --transfer-mode memory < /dev/null > /dev/tty";
      in
      ''
        set previewer ${previewer}
        set cleaner ${cleaner}

        setlocal ~ hidden false # hide hidden files in the home directory
        setlocal ~/media/pictures/screenshots reverse
        map zh setlocal ~ hidden!
      '';
  };

  # pistol -> https://github.com/doronbehar/pistol
  home.file.".config/pistol/pistol.conf".text = ''
    text/* bat --paging=never --color=always %pistol-filename%
  '';
}
