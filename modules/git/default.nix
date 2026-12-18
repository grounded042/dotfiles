{
  config,
  pkgs,
  lib,
  ...
}: {
  imports = [./shared.nix];

  programs.git = {
    enable = true;

    signing = {
      key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDKq+/aX9bH1PAyJXY9q1huLgPzQfkcokYryhiwMl6kw";
      signByDefault = true;
    };

    settings = {
      user = {
        name = "Jon Carl";
        email = "grounded042@joncarl.com";
        useConfigOnly = true;
      };

      github = {
        user = "grounded042";
      };

      difftool = {
        prompt = false;
      };

      diff = {
        tool = "diffmerge";
        # better diff output than default myers
        algorithm = "histogram";
        # highlight moved code blocks in diffs
        colorMoved = "plain";
        # use i/ (index) and w/ (worktree) instead of a/ and b/
        mnemonicPrefix = true;
        # detect file renames in diffs
        renames = true;
      };

      init = {
        # default branch name for new repos
        defaultBranch = "main";
      };

      mergetool = {
        prompt = false;
        keepBackup = false;
      };

      merge.tool = "diffmerge";

      "difftool \"diffmerge\"" = {
        cmd = "diffmerge \"$LOCAL\" \"$REMOTE\"";
      };

      "mergetool \"diffmerge\"" = {
        cmd = "diffmerge --merge --result=\"$MERGED\" \"$LOCAL\" \"$(if test -f \"$BASE\"; then echo \"$BASE\"; else echo \"$LOCAL\"; fi)\" \"$REMOTE\"";
        trustExitCode = true;
      };

      credential = {
        helper = "cache";
      };

      "filter \"media\"" = {
        required = true;
        clean = "git media clean %f";
        smudge = "git media smudge %f";
      };

      "url \"ssh://git@github.com/\"" = {
        insteadOf = "https://github.com/";
      };

      "gpg \"ssh\"" = lib.mkMerge [
        (lib.mkIf pkgs.stdenv.isDarwin {
          program = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign";
        })
        (lib.mkIf pkgs.stdenv.isLinux {
          program = lib.getExe' pkgs._1password-gui "op-ssh-sign";
        })
      ];

      alias = {};
    };
  };
}
