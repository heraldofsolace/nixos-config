importName: _inputs:
let
  overlay = _self: super: rec {
    ${importName} = rec {
      vim-schlepp = super.vimUtils.buildVimPlugin {
        pname = "vim-schlepp";
        version = "2018-05-04";
        src = super.fetchFromGitHub {
          owner = "zirrostig";
          repo = "vim-schlepp";
          rev = "master";
          sha256 = "NNoHvLNIIjZLNHsI3jrhbsHmSO0eOldP0s7nMBMJoXE=";
        };
      };

      inlay-hints-nvim = super.vimUtils.buildVimPlugin {
        pname = "inlay-hints.nvim";
        version = "2025-12-25";
        src = super.fetchFromGitHub {
          owner = "MysticalDevil";
          repo = "inlay-hints.nvim";
          rev = "12c48937702906f67dfbd7f64b1c0d8861635506";
          sha256 = "sha256-zCR7VnFbcWsE52Ytc9IluY1EjKNPxGDTo2quMOekIGE=";
        };
      };
    };
  };
in
overlay
