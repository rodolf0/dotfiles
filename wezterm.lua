local wezterm = require("wezterm")
local config = wezterm.config_builder()

config.window_decorations = "RESIZE"
config.window_frame = {
	border_left_width = "0.2cell",
	border_left_color = "#89b4fa",
	border_right_width = "0.2cell",
	border_right_color = "#89b4fa",
	border_top_height = "0.1cell",
	border_top_color = "#89b4fa",
	border_bottom_height = "0.1cell",
	border_bottom_color = "#89b4fa",
}
config.window_padding = { left = 0, right = 0, top = 0, bottom = 0 }

config.exit_behavior = "Close"
config.color_scheme = "Catppuccin Mocha"
config.audible_bell = "Disabled"
config.max_fps = 120
config.scrollback_lines = 10000
config.initial_cols = 140
config.initial_rows = 40
config.hide_tab_bar_if_only_one_tab = true

config.font = wezterm.font_with_fallback({
	{ family = "JetBrainsMonoNL Nerd Font", weight = "Medium" },
	{ family = "JetBrains Mono NL", weight = "Medium" },
	"Noto Color Emoji",
})
config.font_size = 10.5
config.warn_about_missing_glyphs = false

config.keys = {
	-- Jump between previous command prompts
	{ key = "UpArrow", mods = "SHIFT", action = wezterm.action.ScrollToPrompt(-1) },
	{ key = "DownArrow", mods = "SHIFT", action = wezterm.action.ScrollToPrompt(1) },

	-- Copy output of the last command to clipboard
	{
		key = "x",
		mods = "ALT",
		action = wezterm.action_callback(function(win, pane)
			local zones = pane:get_semantic_zones("Output")
			if #zones > 0 then
				local last_output = pane:get_text_from_semantic_zone(zones[#zones])
				win:copy_to_clipboard(last_output, "Clipboard")
			end
		end),
	},
}

config.selection_word_boundary = " \t\n{}[]()<>\"'`,;:=│┃┆┇┊┋╎╏║"

config.mouse_bindings = {
	-- Select text on plain click without opening links
	{
		event = { Up = { streak = 1, button = "Left" } },
		mods = "NONE",
		action = wezterm.action.CompleteSelection("ClipboardAndPrimarySelection"),
	},
	-- Ctrl-click opens hyperlinks (even with mouse reporting)
	{
		event = { Up = { streak = 1, button = "Left" } },
		mods = "CTRL",
		action = wezterm.action.OpenLinkAtMouseCursor,
		mouse_reporting = true,
	},
	{
		event = { Up = { streak = 1, button = "Left" } },
		mods = "CTRL",
		action = wezterm.action.OpenLinkAtMouseCursor,
	},
	-- Swallow Ctrl-click Down so apps with mouse reporting don't see it
	{
		event = { Down = { streak = 1, button = "Left" } },
		mods = "CTRL",
		action = wezterm.action.Nop,
		mouse_reporting = true,
	},
}

local hyperlink_rules = wezterm.default_hyperlink_rules()
local custom_hyperlink_rules = {
	-- configerator files
	{
		regex = "\\bconfigerator/source/([^[:space:]:$'\"]+)",
		format = "https://www.internalfb.com/intern/diffusion/CF/browse/master/source/$1",
	},
	-- fbcode files
	{
		regex = "\\bfbcode/([^[:space:]:$'\"]+)",
		format = "https://www.internalfb.com/intern/diffusion/FBS/browse/master/fbcode/$1",
	},
	-- fbcode stack-traces
	{
		regex = "\\./((?:zookeeper|delos|delos_core|thrift|zeus|folly)/[^:]+\\.(?:cpp|h|py|cc|hpp)):?([0-9]+|)\\b",
		format = "https://www.internalfb.com/intern/diffusion/FBS/browse/master/fbcode/$1?lines=$2",
	},
	-- Pastes
	{
		regex = "\\bP[0-9]{5,10}\\b",
		format = "https://www.internalfb.com/intern/paste/$0",
	},
	-- Diffs
	{
		regex = "\\bD[0-9]{5,10}\\b",
		format = "https://www.internalfb.com/intern/diff/$0",
	},
	-- Tasks
	{
		regex = "\\b[tT]([0-9]{5,10})\\b",
		format = "https://www.internalfb.com/intern/tasks/?t=$1",
	},
	-- SEVs
	{
		regex = "\\b[sS]([0-9]{5,7})\\b",
		format = "https://www.internalfb.com/intern/sevmanager/view/s/$1/",
	},
	-- TW tasks (must precede TW jobs so task handles are not shadowed)
	{
		regex = "(?:priv|tsp)_(?:[a-z]{3,6})/[-_.[:alnum:]]+/[-_.[:alnum:]]+/[0-9]+",
		format = "https://www.internalfb.com/intern/tupperware/details/task/?handle=$0",
	},
	-- TW jobs
	{
		regex = "(?:priv|tsp)_(?:[a-z]{3,6})/[-_.[:alnum:]]+/[-_.[:alnum:]]+",
		format = "https://www.internalfb.com/intern/tupperware/details/job/?handle=$0",
	},
	-- SMC tiers
	{
		regex = "\\b(?:zelos|zeus|delos|delos_table)\\.[a-zA-Z0-9_.-]+\\b",
		format = "https://www.internalfb.com/intern/smc/properties/?tier_name=$0",
	},
}
for _, rule in ipairs(custom_hyperlink_rules) do
	table.insert(hyperlink_rules, rule)
end
config.hyperlink_rules = hyperlink_rules

return config
