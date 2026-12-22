# Informative jj prompt. Overrides the fish built-in, which only shows a conflict marker.
#
#   (soqy main*+2 "add jj prompt"|±1 +3 -1)
#
#   soqy         change id of the working copy; the unique prefix is highlighted
#   /1  ◆        divergent (with its offset, as in jj log) / immutable
#   main         nearest bookmark at or behind @ (a remote one if no local one is near)
#   *  ??        the remote does not have that bookmark as it is here (it moved, or
#                was never pushed) / the bookmark is conflicted
#   +2           how many non-empty commits @ is past the bookmark
#   "..."        first line of the description; (no desc) if there are changes
#                but no description yet
#   (no desc below)   an unpushed change under @ has no description, which makes
#                jj refuse to push anything on top of it
#   ±N +N -N →N  files modified / added / removed / renamed or copied
#   ✖  ✔         conflict / no changes in the working-copy commit
#
# This prompt never changes jj's state. It never snapshots the working copy: a
# snapshot racing another jj process (second terminal, editor, agent) creates
# divergent changes. So jj is always called with --ignore-working-copy and
# --at-op (see below). File counts are still live in colocated repos, because
# they are read from `git status`. Where git cannot answer (see below) they are
# as of the last jj command.
#
# Cost per prompt:
#   - outside a jj repo, no process is started at all
#   - jj runs only when a jj operation has happened since the last prompt;
#     otherwise its previous answer is reused
#   - git runs on every prompt, which is what keeps the counts live
#
# Settings (universal variables):
#   fish_jj_prompt_live 0            skip the git call; counts as of the last jj command
#   fish_jj_prompt_desc_length N     max description length, default 24; 0 hides it
#   fish_jj_prompt_theme dark|light  only needed if fish cannot tell which one the
#                                    terminal uses (see the grey colour below)

function fish_jj_prompt --description 'Informative jj prompt: change, bookmark, description, file counts'
    # Look for a .jj directory with builtins only, so that outside a jj repo
    # the prompt never pays for starting a jj process. A git repo nested inside a
    # jj repo is not part of it, so stop there and let the git prompt handle it.
    set -l dir (pwd -P 2>/dev/null)
    test -n "$dir"; or return 1 # e.g. the current directory was deleted
    while not test -d "$dir/.jj"
        test "$dir" = /; and return 1
        test -e "$dir/.git"; and return 1
        set dir (path dirname -- $dir)
        test -n "$dir"; or return 1
    end

    command -sq jj; or return 1

    # A clock in whole seconds made from builtins: a file's mtime plus its age.
    set -l now (path mtime -- $dir/.jj)
    test -n "$now"; and set now (math $now + (path mtime -R -- $dir/.jj) 2>/dev/null)

    set -l desc_len 24
    if set -q fish_jj_prompt_desc_length; and string match -qr '^\d+$' -- "$fish_jj_prompt_desc_length"
        set desc_len $fish_jj_prompt_desc_length
    end

    # Which operation to read the repo at. Plain --ignore-working-copy is not fully
    # read-only: after two jj processes have run at once there are two operation
    # heads, and any ordinary jj command would merge them, which is a write.
    # --at-op never merges. The head is named by id (one of them if there are two;
    # the next real jj command reconciles them), which also gives a cache key.
    set -l repo $dir/.jj/repo
    if test -f $repo # a secondary workspace keeps a path to the main repo here
        read -l target <$repo
        string match -q '/*' -- "$target"; or set target $dir/.jj/$target
        set repo $target
    end
    set -l op @
    set -l op_id
    set -l op_heads $repo/op_heads/heads/*
    if set -q op_heads[1]
        set -l id (path basename -- $op_heads[1])
        if string match -qr '^[0-9a-f]+$' -- "$id"
            set op $id
            set op_id $id
        end
    end

    # Nearest bookmark: local ones first, else remote ones. Only the last 100
    # generations are searched, and at most 100 commits past it are looked at,
    # so the work per prompt is bounded whatever the repo looks like.
    set -l near 'coalesce(heads(ancestors(@, 100) & bookmarks()), heads(ancestors(@, 100) & remote_bookmarks()))'

    # Descendants of the unpushed changes below @ that have no description. @ is one
    # of them exactly when such a change exists.
    set -l above_undescribed '((ancestors(@-, 100) & mutable() & description(exact:\"\")) ~ ::remote_bookmarks())+::'

    # One jj call, one diff. The revset is @, the nearest bookmark, and the
    # commits between them (nothing extra when there is no bookmark). Rows printed:
    #   @   the working-copy commit
    #   b   a local bookmark; these only occur on the nearest bookmarked commit
    #   r   a remote bookmark (used only when there are no b rows)
    #   cl  a non-empty commit below @ that has no local bookmark
    #   cr  a non-empty commit below @ that has no remote bookmark
    #
    # The answer depends only on the operation and the workspace, so it is kept
    # per operation: jj runs once after each jj command, not on every prompt.
    # (A change to jj's own config shows up after the next jj command or in a
    # new shell.)
    set -l key "$op_id $dir"
    set -l rows
    if test -n "$op_id"; and test "$__fish_jj_prompt_key" = "$key"
        set rows $__fish_jj_prompt_rows
    else
        set rows (
            command jj log </dev/null 2>/dev/null --no-pager --no-graph --color=never \
                --ignore-working-copy --at-op=$op \
                --revisions "@ | ($near) | latest(($near)::@, 100)" \
                --template '
                    if(current_working_copy,
                        "@\t" ++ change_id.shortest(4).prefix()
                        ++ "\t" ++ change_id.shortest(4).rest()
                        ++ "\t" ++ if(conflict, "1")
                        ++ "\t" ++ if(divergent, change_offset)
                        ++ "\t" ++ if(immutable, "1")
                        ++ "\t" ++ parents.map(|p| p.commit_id()).join(",")
                        ++ "\t" ++ if(parents.filter(|p| p.conflict()), "1")
                        ++ "\t" ++ if(local_bookmarks, "1")
                        ++ "\t" ++ if(remote_bookmarks.filter(|b| b.remote() != "git"), "1")
                        ++ "\t" ++ if(self.contained_in("'$above_undescribed'"), "1")
                        ++ "\t" ++ diff.files().map(|f| f.status()).join(" ")
                        ++ "\t" ++ description.first_line()
                        ++ "\n",
                        if(!empty || parents.len() > 1,
                            if(!local_bookmarks, "cl\n")
                            ++ if(!remote_bookmarks.filter(|b| b.remote() != "git"), "cr\n")
                        )
                    )
                    ++ local_bookmarks.map(|b|
                        "b\t" ++ b.name() ++ "\t" ++ if(b.conflict(), "??",
                            if(!b.synced(), "*",
                                if(!remote_bookmarks.filter(|r| r.remote() != "git" && r.name() == b.name()), "new")
                            )
                        ) ++ "\n"
                    ).join("")
                    ++ remote_bookmarks.filter(|b| b.remote() != "git").map(|b|
                        "r\t" ++ b.name() ++ "@" ++ b.remote() ++ "\n"
                    ).join("")
                '
        )
        or return 1

        # Descriptions and names come from commits, possibly someone else's. Strip
        # control characters (all but tab, the field separator) so they cannot
        # send escape sequences to the terminal.
        set rows (string replace -ra '[\x00-\x08\x0a-\x1f\x7f\x{80}-\x{9f}]' '' -- $rows)

        if test -n "$op_id"
            set -g __fish_jj_prompt_key $key
            set -g __fish_jj_prompt_rows $rows
            # A jj operation may have rewritten git's index: see the git call below.
            set -e __fish_jj_prompt_settle
            test -n "$now"; and set -g __fish_jj_prompt_settle (math $now + 2)
        end
    end

    set -l prefix
    set -l rest
    set -l conflict
    set -l divergent
    set -l immutable
    set -l parent_ids
    set -l parent_conflict
    set -l at_local
    set -l at_remote
    set -l undescribed_below
    set -l statuses
    set -l desc
    set -l local_names
    set -l local_marks
    set -l remote_names
    # The cl/cr rows only need counting; the loop below skips them.
    set -l below_local (count (string match -- cl $rows))
    set -l below_remote (count (string match -- cr $rows))
    for row in (string match -rv -- '^c[lr]$' $rows)
        # The description comes last so that a tab inside it cannot shift fields.
        set -l f (string split -m 12 \t -- $row)
        switch $f[1]
            case @
                set prefix $f[2]
                set rest $f[3]
                set conflict $f[4]
                set divergent $f[5]
                set immutable $f[6]
                set parent_ids $f[7]
                set parent_conflict $f[8]
                set at_local $f[9]
                set at_remote $f[10]
                set undescribed_below $f[11]
                set statuses (string split -n ' ' -- $f[12])
                set desc (string replace -a \t ' ' -- $f[13])
            case b
                set -a local_names $f[2]
                set -a local_marks "$f[3]"
            case r
                set -a remote_names $f[2]
        end
    end
    test -n "$prefix"; or return 1

    # File counts as jj knows them, i.e. as of its last snapshot.
    set -l modified (count (string match -- modified $statuses))
    set -l added (count (string match -- added $statuses))
    set -l removed (count (string match -- removed $statuses))
    set -l renamed (count (string match -r -- '^(?:renamed|copied)$' $statuses))

    # Live file counts. In a colocated repo git reads the same working copy, and
    # never touches jj's state. Its answer is only used when it compares against
    # the same commit and files as jj:
    #   - git HEAD is exactly the single parent of @ (rules out merges, a .git that
    #     belongs to something else, and a HEAD jj has not exported yet)
    #   - that parent has no conflict (jj stores conflicts as special trees that
    #     git would report as a pile of deletions)
    #   - the checkout is not sparse (git reports the left-out files as deleted)
    if test "$fish_jj_prompt_live" != 0; and test -z "$parent_conflict"; and test -e "$dir/.git"
        # git normally runs without taking its index lock, so the prompt never
        # blocks another git or jj command. The exception is right after a jj
        # operation. jj writes git's index without the per-file timestamps git uses
        # to skip unchanged files, and a lock-free git cannot save them, so it would
        # re-read all of those files on every prompt. With the lock, git saves the
        # timestamps once. git does not trust a timestamp from the same second as
        # the index, so the lock stays allowed until one call has run at least 2
        # seconds after the operation. (jj waits up to a second for the lock.)
        set -l locks --no-optional-locks
        if set -q __fish_jj_prompt_settle[1]
            set locks
            if test -z "$now"; or test "$now" -ge "$__fish_jj_prompt_settle"
                set -e __fish_jj_prompt_settle
            end
        end
        set -l lines (command git -C $dir -c core.quotePath=false $locks status \
            --porcelain=v2 --branch --untracked-files=all --ignore-submodules=all 2>/dev/null)
        set -l head (string match -r -- '^# branch\.oid (\S+)' $lines)[2]
        set -l same_parent 0
        test -n "$head"; and test "$head" = "$parent_ids"; and set same_parent 1
        # A repo with no commits yet: git says "(initial)", jj's parent is the root.
        test "$head" = "(initial)"; and string match -qr '^0+$' -- "$parent_ids"; and set same_parent 1
        if test $same_parent = 1
            # jj does not count git repos nested in this one, which git lists as a
            # path ending in a slash.
            set -l entries (string match -rv -- '^#|^\? .*/"?$' $lines)
            # Each entry is counted once: renames first, then adds, then removals.
            set -l g_renamed (count (string match -r -- '^2 ' $entries))
            set entries (string match -rv -- '^2 ' $entries)
            set -l g_added (count (string match -r -- '^(?:\? |1 (?:A.|.A) )' $entries))
            set entries (string match -rv -- '^(?:\? |1 (?:A.|.A) )' $entries)
            set -l g_removed (count (string match -r -- '^1 (?:D.|.D) ' $entries))
            set entries (string match -rv -- '^1 (?:D.|.D) ' $entries)
            set -l g_modified (count $entries)

            # A new file that jj has registered and that was then deleted again is
            # no change at all, but git lists it as a deletion, or as the source of a
            # rename. It looks the same as an empty file from the parent commit (both
            # show the hash of empty content, SHA-1 or SHA-256), so ask git which of
            # those files the parent commit really has.
            set -l empty '\S+ \d+ \d+ \d+ (?:e69de29bb2d1|473a0f4c3be8)\S+ \S+ '
            set -l gone (string replace -rf -- "^1 \.D $empty" '' $lines)
            set -l moved (string replace -rf -- "^2 \.R $empty.*\t" '' $lines)
            if set -q gone[1]; or set -q moved[1]
                set -l real (command git -C $dir -c core.quotePath=false ls-tree \
                    --name-only HEAD -- $gone $moved 2>/dev/null)
                for file in $gone
                    contains -- $file $real; or set g_removed (math $g_removed - 1)
                end
                for file in $moved
                    contains -- $file $real; and continue
                    set g_renamed (math $g_renamed - 1)
                    set g_added (math $g_added + 1)
                end
            end

            # Deletions jj has not seen are either real ones made since the last
            # jj command, or files a sparse checkout leaves out. Only then is a
            # second jj call needed to tell them apart. Sparse patterns are stored
            # in the working-copy state file, not in the operation log, so the
            # answer is cached per mtime of that file. Mtimes have whole-second
            # resolution, so the answer is only cached once the file is 2 seconds
            # old; a newer file could still change without its mtime moving.
            set -l trust_git 1
            if test $g_removed -gt $removed
                set -l tree_state $dir/.jj/working_copy/tree_state
                set -l mtime (path mtime -- $tree_state)
                set -l stamp "$mtime $dir"
                if test -z "$mtime"; or test "$__fish_jj_prompt_sparse_key" != "$stamp"
                    set -g __fish_jj_prompt_sparse (
                        command jj sparse list --ignore-working-copy --at-op=$op 2>/dev/null | string collect
                    )
                    set -e __fish_jj_prompt_sparse_key
                    set -l age (path mtime -R -- $tree_state)
                    test -n "$age"; and test "$age" -ge 2; and set -g __fish_jj_prompt_sparse_key $stamp
                end
                test "$__fish_jj_prompt_sparse" = .; or set trust_git 0
            end
            if test $trust_git = 1
                set modified $g_modified
                set added $g_added
                set removed $g_removed
                set renamed $g_renamed
            end
        end
    end

    # Does @ itself count as a commit past the bookmark? Decided from the counts
    # above rather than from jj, so that it agrees with them when they are live.
    set -l changed 0
    if test (math $modified + $added + $removed + $renamed) -gt 0; or string match -q '*,*' -- "$parent_ids"
        set changed 1
    end

    set -l names
    set -l marks
    set -l distance 0
    if set -q local_names[1]
        set names $local_names
        set marks $local_marks
        set distance $below_local
        test $changed = 1; and test -z "$at_local"; and set distance (math $distance + 1)
    else if set -q remote_names[1]
        set names $remote_names
        set distance $below_remote
        test $changed = 1; and test -z "$at_remote"; and set distance (math $distance + 1)
    end

    # Colours are jj's own defaults (`jj config list --include-defaults colors`),
    # so a colour means the same thing here as in `jj log` and `jj st` output.
    set -l c_change magenta --bold # change id prefix
    # Grey for secondary text: rest of the id, distance, description. jj uses
    # "bright black", but no single palette grey is readable on both light and
    # dark backgrounds (bright black on a black background can be as low as 3:1,
    # as in Modus Vivendi), so pick by the terminal's theme: light grey on dark,
    # dark grey on light.
    set -l theme $fish_terminal_color_theme
    set -q fish_jj_prompt_theme; and set theme $fish_jj_prompt_theme
    set -l c_muted brblack
    test "$theme" = dark; and set c_muted white
    set -l c_bookmark magenta
    set -l c_attention yellow # things to act on: no description, unpushed bookmark
    set -l c_bad red # conflict, divergent
    set -l c_immutable brcyan --bold
    set -l c_modified cyan # also renamed
    set -l c_added green
    set -l c_removed red
    set -l c_clean green --bold
    set -l normal (set_color normal)

    # Change id, the way jj itself prints it: unique prefix bright, rest muted.
    # A divergent id is red and carries its offset, e.g. soqy/1.
    test -n "$divergent"; and set c_change $c_bad --bold
    set -l out " ("(set_color $c_change)$prefix$normal(set_color $c_muted)$rest$normal
    test -n "$divergent"; and set out $out(set_color $c_bad)"/$divergent"$normal
    test -n "$immutable"; and set out $out(set_color $c_immutable)"◆"$normal

    # Bookmarks: at most two names, each with its own mark: * unsynced, ?? conflicted.
    # One that was never pushed also gets a *, unless the repo has no remote at all.
    if set -q names[1]
        set -l has_remote 0
        if contains -- new $marks; and test -f $repo/store/git_target
            read -l git_dir <$repo/store/git_target
            string match -q '/*' -- "$git_dir"; or set git_dir $repo/store/$git_dir
            test -f $git_dir/config; and string match -q '*[remote "*' <$git_dir/config; and set has_remote 1
        end
        set -l shown
        for i in 1 2
            set -q names[$i]; or break
            set -l label (set_color $c_bookmark)$names[$i]$normal
            if test "$marks[$i]" = "*"; or test "$marks[$i]$has_remote" = new1
                set label $label(set_color $c_attention)"*"$normal
            else if test "$marks[$i]" = "??"
                set label $label(set_color $c_bad)"??"$normal
            end
            set -a shown $label
        end
        set out $out" "(string join , -- $shown)
        set -q names[3]; and set out $out",…"
        test $distance -gt 99; and set distance 99…
        test "$distance" != 0; and set out $out(set_color $c_muted)"+$distance"$normal
    end

    if test $desc_len -gt 0
        if test -n "$desc"
            set out $out" "(set_color $c_muted)'"'(string shorten -m $desc_len -- $desc)'"'$normal
        else if test $changed = 1
            set out $out" "(set_color $c_attention)"(no desc)"$normal
        end
    end
    test -n "$undescribed_below"; and set out $out" "(set_color $c_attention)"(no desc below)"$normal

    set -l state
    test -n "$conflict"; and set -a state (set_color $c_bad)"✖"$normal
    test $modified -gt 0; and set -a state (set_color $c_modified)"±$modified"$normal
    test $added -gt 0; and set -a state (set_color $c_added)"+$added"$normal
    test $removed -gt 0; and set -a state (set_color $c_removed)"-$removed"$normal
    test $renamed -gt 0; and set -a state (set_color $c_modified)"→$renamed"$normal
    if not set -q state[1]
        set state (set_color $c_clean)"✔"$normal
    end

    printf '%s|%s)' $out (string join ' ' -- $state)
end
