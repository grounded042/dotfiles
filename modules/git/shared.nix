{...}: {
  programs.git = {
    enable = true;
    settings = {
      color = {
        ui = "auto";
        branch = {
          current = "yellow reverse";
          local = "yellow";
          remote = "green";
        };
        diff = {
          meta = "yellow bold";
          frag = "magenta bold";
          old = "red bold";
          new = "green bold";
        };
        status = {
          added = "yellow";
          changed = "green";
          untracked = "cyan";
        };
      };

      advice = {
        statusHints = false;
      };

      gui = {
        fontdiff = "-family Monaco -size 10 -weight normal -slant roman -underline 0 -overstrike 0";
      };

      core = {
        excludesfile = "~/.gitignore";
        quotepath = false;
        autocrlf = "input";
        safecrlf = "warn";
        editor = "vim";
        # faster git status via filesystem monitoring
        fsmonitor = true;
        # cache untracked file info for performance
        untrackedCache = true;
      };

      apply = {
        whitespace = "nowarn";
      };

      # format list output (branches, tags) in columns
      column.ui = "auto";

      # sort branches by most recent commit
      branch.sort = "-committerdate";

      # sort tags by semantic version
      tag.sort = "version:refname";

      rerere = {
        enabled = 1;
        # automatically stage rerere-resolved conflicts
        autoupdate = true;
      };

      merge = {
        stat = true;
        # show original base in conflict markers
        conflictstyle = "zdiff3";
      };

      "filter \"tabspace\"" = {
        clean = "expand -t 4";
      };

      push = {
        default = "simple";
        # auto-create upstream tracking on first push
        autoSetupRemote = true;
      };

      fetch = {
        # remove stale remote-tracking refs
        prune = true;
        # remove stale remote tags
        pruneTags = true;
        # fetch from all remotes
        all = true;
      };

      "filter \"lfs\"" = {
        clean = "git-lfs clean -- %f";
        smudge = "git-lfs smudge -- %f";
        process = "git-lfs filter-process";
        required = true;
      };

      # suggest corrections for mistyped commands
      help.autocorrect = "prompt";

      rebase = {
        # auto-squash fixup! commits during rebase
        autoSquash = true;
        # auto-stash before rebase
        autoStash = true;
        # move stacked branch pointers on rebase
        updateRefs = true;
      };

      pull = {
        rebase = true;
      };

      gpg = {
        format = "ssh";
      };
    };
  };
}
