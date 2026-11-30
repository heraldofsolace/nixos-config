{
  blazar.shells.starship.homeManager = {
    # Starship - A customizable prompt for any shell.
    programs.starship = {
      enable = true;
      enableTransience = true;
      # presets = [
      #   "nerd-font-symbols"
      #   "bracketed-segments"
      # ];
      settings = {
        # Get editor completions based on the config schema
        "$schema" = "https://starship.rs/config-schema.json";
        # Two lines: where you are and the repo state on the left; what a command cost, background jobs and the
        # toolchain on the right, out of the way. fish's transient prompt (enableTransience) collapses old prompts
        # to just the character, so scrollback stays clean.
        format = "$directory$git_branch$git_status$git_state$line_break$character";
        right_format = "$cmd_duration$jobs$nix_shell$python$nodejs$rust$golang$status";
        git_branch.format = "[$branch]($style) ";
        git_branch.style = "bold green";
        git_status.format = "[$all_status$ahead_behind]($style) ";
        git_status.style = "red";
        cmd_duration = {
          min_time = 2000;
          format = "[$duration]($style) ";
          style = "yellow";
        };
        nix_shell = {
          format = "[$symbol$state]($style) ";
          symbol = "nix ";
          style = "bold blue";
        };
        status = {
          disabled = false;
          format = "[$status]($style) ";
          style = "red";
        };
        directory.truncation_length = 3;
        # Names resolve through the Stylix palette: red is the base08 accent,
        # yellow the warm sand base0A.
        character = {
          success_symbol = "[❯](bold red)";
          error_symbol = "[❯](bold yellow)";
        };
        directory.style = "bold yellow";
        # [](#9A348E)\
        # $os\
        # $username\
        # [](bg:#DA627D fg:#9A348E)\
        # $directory\
        # [](fg:#DA627D bg:#FCA17D)\
        # $git_branch\
        # $git_status\
        # [](fg:#FCA17D bg:#86BBD8)\
        # $c\
        # $elixir\
        # $elm\
        # $golang\
        # $gradle\
        # $haskell\
        # $java\
        # $julia\
        # $nodejs\
        # $nim\
        # $rust\
        # $scala\
        # [](fg:#86BBD8 bg:#06969A)\
        # $docker_context\
        # [](fg:#06969A bg:#33658A)\
        # $time\
        # [ ](fg:#33658A)\
        #

        # Disable the blank line at the start of the prompt
        add_newline = true;

        # You can also replace your username with a neat symbol like   or disable this
        # and use the os module below
        # [username]
        # show_always = true
        # style_user = "bg:#9A348E"
        # style_root = "bg:#9A348E"
        # format = '[$user ]($style)'
        # disabled = false

        # An alternative to the username module which displays a symbol that
        # represents the current operating system
        # [os]
        # style = "bg:#9A348E"
        # disabled = true # Disabled by default

        # [directory]
        # style = "bg:#DA627D"
        # format = "[ $path ]($style)"
        # truncation_length = 3
        # truncation_symbol = "…/"

        # Here is how you can shorten some long paths by text replacement
        # similar to mapped_locations in Oh My Posh:
        directory.substitutions = {
          "Documents" = "󰈙 ";
          "Downloads" = " ";
          "Music" = " ";
          "Pictures" = " ";
        };
        # Keep in mind that the order matters. For example:
        # "Important Documents" = " 󰈙 "
        # will not be replaced, because "Documents" was already substituted before.
        # So either put "Important Documents" before "Documents" or use the substituted version:
        # "Important 󰈙 " = " 󰈙 "

        # [c]
        # symbol = " "
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [docker_context]
        # symbol = " "
        # style = "bg:#06969A"
        # format = '[ $symbol $context ]($style)'

        # [elixir]
        # symbol = " "
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [elm]
        # symbol = " "
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [git_branch]
        # symbol = ""
        # style = "bg:#FCA17D"
        # format = '[ $symbol $branch ]($style)'

        # [git_status]
        # style = "bg:#FCA17D"
        # format = '[$all_status$ahead_behind ]($style)'

        # [golang]
        # symbol = " "
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [gradle]
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [haskell]
        # symbol = " "
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [java]
        # symbol = " "
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [julia]
        # symbol = " "
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [nodejs]
        # symbol = ""
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [nim]
        # symbol = "󰆥 "
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [rust]
        # symbol = ""
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [scala]
        # symbol = " "
        # style = "bg:#86BBD8"
        # format = '[ $symbol ($version) ]($style)'

        # [time]
        # disabled = false
        # time_format = "%R" # Hour:Minute Format
        # style = "bg:#33658A"
        # format = '[ ♥ $time ]($style)'
      };
    };
  };
}
