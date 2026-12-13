# Yazi theme generated from the Sushi theme's colors. Edit the template
# (~/.config/sushi/themed/yazi.toml.tpl overrides it), not the output.

[mgr]
cwd = { fg = "{{ cyan }}" }
hovered = { fg = "{{ background }}", bg = "{{ accent }}" }
preview_hovered = { fg = "{{ background }}", bg = "{{ accent }}" }
find_keyword = { fg = "{{ yellow }}", bold = true, italic = true, underline = true }
find_position = { fg = "{{ magenta }}", bg = "reset", bold = true, italic = true }
marker_copied = { fg = "{{ green }}", bg = "{{ green }}" }
marker_cut = { fg = "{{ red }}", bg = "{{ red }}" }
marker_marked = { fg = "{{ cyan }}", bg = "{{ cyan }}" }
marker_selected = { fg = "{{ yellow }}", bg = "{{ yellow }}" }
count_copied = { fg = "{{ background }}", bg = "{{ green }}" }
count_cut = { fg = "{{ background }}", bg = "{{ red }}" }
count_selected = { fg = "{{ background }}", bg = "{{ yellow }}" }
border_style = { fg = "{{ muted }}" }

[tabs]
active = { fg = "{{ background }}", bg = "{{ accent }}", bold = true }
inactive = { fg = "{{ foreground }}", bg = "{{ selection }}" }

[mode]
normal_main = { fg = "{{ background }}", bg = "{{ accent }}", bold = true }
normal_alt = { fg = "{{ accent }}", bg = "{{ selection }}" }
select_main = { fg = "{{ background }}", bg = "{{ green }}", bold = true }
select_alt = { fg = "{{ green }}", bg = "{{ selection }}" }
unset_main = { fg = "{{ background }}", bg = "{{ magenta }}", bold = true }
unset_alt = { fg = "{{ magenta }}", bg = "{{ selection }}" }

[status]
overall = { fg = "{{ foreground }}", bg = "{{ dark_background }}" }
sep_left = { open = "", close = "" }
sep_right = { open = "", close = "" }
perm_type = { fg = "{{ blue }}" }
perm_read = { fg = "{{ yellow }}" }
perm_write = { fg = "{{ red }}" }
perm_exec = { fg = "{{ green }}" }
perm_sep = { fg = "{{ muted }}" }
progress_label = { fg = "{{ foreground }}", bold = true }
progress_normal = { fg = "{{ accent }}", bg = "{{ selection }}" }
progress_error = { fg = "{{ red }}", bg = "{{ selection }}" }

[which]
cols = 3
mask = { bg = "{{ dark_background }}" }
cand = { fg = "{{ cyan }}" }
rest = { fg = "{{ dark_foreground }}" }
desc = { fg = "{{ foreground }}" }
separator = "  "
separator_style = { fg = "{{ muted }}" }

[confirm]
border = { fg = "{{ accent }}" }
title = { fg = "{{ accent }}" }
body = { fg = "{{ foreground }}" }
list = { fg = "{{ foreground }}" }
btn_yes = { fg = "{{ background }}", bg = "{{ accent }}" }
btn_no = { fg = "{{ foreground }}", bg = "{{ selection }}" }
btn_labels = ["  [Y]es  ", "  (N)o  "]

[spot]
border = { fg = "{{ accent }}" }
title = { fg = "{{ accent }}" }
tbl_col = { fg = "{{ accent }}" }
tbl_cell = { fg = "{{ background }}", bg = "{{ accent }}" }

[notify]
title_info = { fg = "{{ green }}" }
title_warn = { fg = "{{ yellow }}" }
title_error = { fg = "{{ red }}" }

[pick]
border = { fg = "{{ accent }}" }
active = { fg = "{{ background }}", bg = "{{ accent }}" }
inactive = { fg = "{{ foreground }}" }

[input]
border = { fg = "{{ accent }}" }
title = { fg = "{{ accent }}" }
value = { fg = "{{ foreground }}" }
selected = { bg = "{{ selection }}" }

[cmp]
border = { fg = "{{ accent }}" }
active = { fg = "{{ background }}", bg = "{{ accent }}" }
inactive = { fg = "{{ foreground }}" }

[tasks]
border = { fg = "{{ accent }}" }
title = { fg = "{{ accent }}" }
hovered = { fg = "{{ background }}", bg = "{{ accent }}" }

[help]
on = { fg = "{{ cyan }}" }
run = { fg = "{{ magenta }}" }
desc = { fg = "{{ foreground }}" }
hovered = { fg = "{{ background }}", bg = "{{ accent }}" }
footer = { fg = "{{ foreground }}", bg = "{{ selection }}" }

[filetype]
rules = [
  { mime = "image/*", fg = "{{ yellow }}" },
  { mime = "{audio,video}/*", fg = "{{ magenta }}" },
  { mime = "application/{zip,rar,7z*,tar,gzip,xz,zstd,bzip*,lzma,compress,archive,cpio,arj,xar,ms-cab*}", fg = "{{ red }}" },
  { mime = "application/{pdf,doc,rtf}", fg = "{{ cyan }}" },
  { url = "*", is = "orphan", bg = "{{ red }}", fg = "{{ background }}" },
  { url = "*", is = "exec", fg = "{{ green }}" },
  { url = "*/", fg = "{{ blue }}" },
  { url = "*", fg = "{{ foreground }}" },
]
