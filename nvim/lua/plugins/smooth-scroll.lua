return {
	"smooth-scroll",
	virtual = true,
	lazy = false,
	dependencies = { "folke/snacks.nvim" },
	config = function()
		local uv = vim.uv or vim.loop
		local CTRL_E = vim.keycode("<C-e>")
		local CTRL_Y = vim.keycode("<C-y>")

		-- Single-key scroll triggers that handle in-flight continuation/reversal themselves.
		-- Other keys (including zt/zz/zb, operators like dd, or i) snap any active scroll
		-- to its exact target_view via vim.on_key before Neovim processes the key.
		local SCROLL_KEYS = {
			[vim.keycode("<C-d>")] = true,
			[vim.keycode("<C-u>")] = true,
			[vim.keycode("<C-f>")] = true,
			[vim.keycode("<C-b>")] = true,
			[vim.keycode("<C-e>")] = true,
			[vim.keycode("<C-y>")] = true,
		}

		---@type table<integer, table>
		local states = {}
		local stepping = false

		---Exact signed display-row distance between two winsaveview() snapshots,
		---accounting for folds, virt_lines/diff filler (topfill), and smoothscroll (skipcol).
		local function view_rows_between(win, a, b)
			local r0 = math.min(a.topline, b.topline) - 1
			local function pos(v)
				local row = v.topline - 1
				local before = (row > r0)
						and vim.api.nvim_win_text_height(win, { start_row = r0, end_row = row - 1 }).all
					or 0
				local total_fill = vim.api.nvim_win_text_height(
					win,
					{ start_row = row, end_row = row, end_vcol = 0 }
				).fill
				local skipped_fill = total_fill - (v.topfill or 0)
				local skipped_wrap = ((v.skipcol or 0) > 0)
						and vim.api.nvim_win_text_height(
							win,
							{ start_row = row, start_vcol = 0, end_row = row, end_vcol = v.skipcol }
						).all
					or 0
				return before + skipped_fill + skipped_wrap
			end
			return pos(b) - pos(a)
		end

		local function restore_win(state, snap_to_target)
			states[state.win] = nil
			if state.anim then
				state.anim:stop()
				state.anim = nil
			end
			if vim.api.nvim_win_is_valid(state.win) then
				if state.saved_local_so ~= nil then
					vim.wo[state.win].scrolloff = state.saved_local_so
				end
				if
					snap_to_target
					and vim.api.nvim_buf_is_valid(state.buf)
					and vim.api.nvim_win_get_buf(state.win) == state.buf
					and vim.api.nvim_buf_get_changedtick(state.buf) == state.changedtick
				then
					vim.api.nvim_win_call(state.win, function()
						vim.fn.winrestview(state.target_view)
					end)
				end
			end
		end

		local function should_bypass(buf)
			return vim.o.paste
				or vim.fn.reg_recording() ~= ""
				or vim.fn.reg_executing() ~= ""
				or vim.bo[buf].buftype == "terminal"
				or not Snacks.animate.enabled({ buf = buf, name = "scroll" })
		end

		local function run_normal(cmd)
			stepping = true
			local ok = pcall(vim.cmd, "keepjumps normal! " .. cmd)
			stepping = false
			return ok
		end

		local function animate_scroll(opts)
			local win = vim.api.nvim_get_current_win()
			local buf = vim.api.nvim_win_get_buf(win)

			if should_bypass(buf) then
				if states[win] then
					restore_win(states[win], true)
				end
				opts.apply_target()
				return
			end

			local now = uv.hrtime() / 1e6
			local prev = states[win]
			local saved_local_so
			local start_view, start_wl
			local is_repeat = false

			if prev then
				if prev.anim then
					prev.anim:stop()
					prev.anim = nil
				end
				states[win] = nil
				saved_local_so = prev.saved_local_so
				is_repeat = (now - prev.last_ms) <= 150 and prev.dir == opts.dir
				start_view = vim.fn.winsaveview()
				start_wl = vim.fn.winline()
				if saved_local_so ~= nil then
					vim.wo[win].scrolloff = saved_local_so
				end
				if not opts.zero_scrolloff then
					saved_local_so = nil
				elseif saved_local_so == nil then
					saved_local_so = vim.api.nvim_get_option_value("scrolloff", { scope = "local", win = win })
				end
				if opts.dir and prev.dir == opts.dir and prev.move_cursor == opts.move_cursor then
					local rem = prev.total_rows - prev.done_rows
					if rem <= (opts.step_count or 0) then
						vim.fn.winrestview(prev.target_view)
					else
						vim.fn.winrestview(start_view)
					end
				else
					vim.fn.winrestview(start_view)
				end
			else
				saved_local_so = opts.zero_scrolloff
						and vim.api.nvim_get_option_value("scrolloff", { scope = "local", win = win })
					or nil
				start_view = vim.fn.winsaveview()
				start_wl = vim.fn.winline()
			end

			opts.apply_target()
			local target_view = vim.fn.winsaveview()
			local target_wl = vim.fn.winline()

			local signed_view = view_rows_between(win, start_view, target_view)
			local dir = opts.dir or (signed_view >= 0 and 1 or -1)
			local view_steps = (dir * signed_view > 0) and math.abs(signed_view) or 0
			local cursor_lead = opts.move_cursor and math.max(0, dir * (target_wl - start_wl)) or 0
			local total_rows = cursor_lead + view_steps

			if total_rows == 0 then
				return
			end

			vim.fn.winrestview(start_view)
			if saved_local_so ~= nil then
				vim.wo[win].scrolloff = 0
			end

			local state = {
				win = win,
				buf = buf,
				changedtick = vim.api.nvim_buf_get_changedtick(buf),
				saved_local_so = saved_local_so,
				start_view = start_view,
				target_view = target_view,
				start_wl = start_wl,
				target_wl = target_wl,
				dir = dir,
				move_cursor = opts.move_cursor,
				cursor_lead = cursor_lead,
				view_steps = view_steps,
				total_rows = total_rows,
				done_rows = 0,
				done_view = 0,
				last_ms = now,
			}
			states[win] = state

			local duration = is_repeat and { step = 4, total = 60 }
				or { step = opts.step_ms or 12, total = opts.total_ms or 220 }
			local easing = is_repeat and "linear" or (opts.easing or "outQuad")

			state.anim = Snacks.animate(0, total_rows, function(value, ctx)
				if
					states[win] ~= state
					or not vim.api.nvim_win_is_valid(win)
					or not vim.api.nvim_buf_is_valid(buf)
					or vim.api.nvim_win_get_buf(win) ~= buf
					or vim.api.nvim_buf_get_changedtick(buf) ~= state.changedtick
				then
					restore_win(state, false)
					return
				end

				if ctx.done then
					restore_win(state, true)
					return
				end

				state.done_rows = value
				vim.api.nvim_win_call(win, function()
					local desired_view = math.max(0, value - state.cursor_lead)
					local dv = desired_view - state.done_view
					if dv > 0 then
						state.done_view = desired_view
						run_normal(("%d%s"):format(dv, state.dir > 0 and CTRL_E or CTRL_Y))
					end

					if state.move_cursor then
						local desired_wl
						if value <= state.cursor_lead then
							desired_wl = state.start_wl + state.dir * value
						elseif state.cursor_lead > 0 or state.view_steps == 0 then
							desired_wl = state.target_wl
						else
							desired_wl = math.floor(
								state.start_wl
									+ (state.target_wl - state.start_wl) * (desired_view / state.view_steps)
									+ 0.5
							)
						end
						local move_cmd = state.dir > 0 and "gj" or "gk"
						while state.dir * (vim.fn.winline() - desired_wl) < 0 do
							local prev_wl = vim.fn.winline()
							local prev_pos = vim.api.nvim_win_get_cursor(win)
							if not run_normal(move_cmd) then
								break
							end
							local cur_pos = vim.api.nvim_win_get_cursor(win)
							if
								vim.fn.winline() == prev_wl
								and cur_pos[1] == prev_pos[1]
								and cur_pos[2] == prev_pos[2]
							then
								break
							end
						end
					end
				end)
			end, {
				int = true,
				id = "edge_scroll_" .. win,
				buf = buf,
				duration = duration,
				easing = easing,
			})
		end

		-- Snap any in-flight scroll to target_view immediately before non-scroll keys run
		vim.on_key(function(_, typed)
			if stepping or not typed or typed == "" or SCROLL_KEYS[typed] then
				return
			end
			pcall(function()
				local win = vim.api.nvim_get_current_win()
				if states[win] then
					restore_win(states[win], true)
				end
			end)
		end, vim.api.nvim_create_namespace("edge_smooth_scroll"))

		-- Ensure window-local scrolloff=0 never leaks on programmatic window/buffer/mode switches
		vim.api.nvim_create_autocmd({ "WinLeave", "BufLeave", "InsertEnter" }, {
			group = vim.api.nvim_create_augroup("edge_smooth_scroll", { clear = true }),
			callback = function()
				for _, st in pairs(vim.tbl_values(states)) do
					restore_win(st, false)
				end
			end,
		})

		local function map_edge(lhs, get_lines, total_ms, desc)
			vim.keymap.set({ "n", "x" }, lhs, function()
				local n = get_lines()
				if n == 0 then
					return
				end
				local dir = n > 0 and 1 or -1
				local count = math.abs(n)
				animate_scroll({
					dir = dir,
					move_cursor = true,
					zero_scrolloff = true,
					step_count = count,
					total_ms = total_ms,
					apply_target = function()
						run_normal(("%d%s"):format(count, dir > 0 and "gj" or "gk"))
					end,
				})
			end, { silent = true, desc = desc })
		end

		local function map_view(lhs, dir, desc)
			vim.keymap.set({ "n", "x" }, lhs, function()
				local count = vim.v.count > 0 and vim.v.count
					or math.max(1, math.floor(vim.api.nvim_win_get_height(0) * 0.1 + 0.5))
				animate_scroll({
					dir = dir,
					move_cursor = false,
					zero_scrolloff = false,
					step_count = count,
					step_ms = 10,
					total_ms = 100,
					apply_target = function()
						run_normal(("%d%s"):format(count, dir > 0 and CTRL_E or CTRL_Y))
					end,
				})
			end, { silent = true, desc = desc })
		end

		local function map_z(cmd, desc)
			vim.keymap.set({ "n", "x" }, cmd, function()
				local prefix = vim.v.count > 0 and tostring(vim.v.count) or ""
				animate_scroll({
					move_cursor = false,
					zero_scrolloff = true,
					total_ms = 200,
					apply_target = function()
						run_normal(prefix .. cmd)
					end,
				})
			end, { silent = true, desc = desc })
		end

		map_edge("<C-d>", function()
			if vim.v.count > 0 then
				vim.wo.scroll = vim.v.count
			end
			return math.max(1, vim.wo.scroll)
		end, 220, "Smooth scroll down (cursor to edge first)")

		map_edge("<C-u>", function()
			if vim.v.count > 0 then
				vim.wo.scroll = vim.v.count
			end
			return -math.max(1, vim.wo.scroll)
		end, 220, "Smooth scroll up (cursor to edge first)")

		map_edge("<C-f>", function()
			return vim.v.count1 * vim.api.nvim_win_get_height(0)
		end, 380, "Smooth page down (cursor to edge first)")

		map_edge("<C-b>", function()
			return -vim.v.count1 * vim.api.nvim_win_get_height(0)
		end, 380, "Smooth page up (cursor to edge first)")

		map_view("<C-e>", 1, "Smooth scroll view down")
		map_view("<C-y>", -1, "Smooth scroll view up")

		map_z("zt", "Smooth scroll cursor line to top")
		map_z("zz", "Smooth scroll cursor line to center")
		map_z("zb", "Smooth scroll cursor line to bottom")
	end,
}
