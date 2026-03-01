local M = {}

-- Config defaults
M.config = {
	python_cmd = "uv run",
	printer_vendor_id = "0x04B8",
	printer_product_id = "0x0E39",
	line_width = 48,
}

-- Get the plugin directory dynamically
local function get_plugin_dir()
	local str = debug.getinfo(2, "S").source:sub(2)
	return vim.fn.fnamemodify(str, ":h:h:h") .. "/scripts"
end

M.config.script_dir = get_plugin_dir()

-- Setup function to override defaults
function M.setup(opts)
	M.config = vim.tbl_deep_extend("force", M.config, opts or {})
	-- Update script_dir after user config
	M.config.script_dir = get_plugin_dir()
end

-- Word wrap text to printer width
local function wrap_text(text, width)
	local lines = {}
	local current_line = ""

	for word in text:gmatch("%S+") do
		local test_line = current_line == "" and word or (current_line .. " " .. word)

		if #test_line <= width then
			current_line = test_line
		else
			if current_line ~= "" then
				table.insert(lines, current_line)
			end

			if #word > width then
				while #word > width do
					table.insert(lines, word:sub(1, width))
					word = word:sub(width + 1)
				end
				current_line = word
			else
				current_line = word
			end
		end
	end

	if current_line ~= "" then
		table.insert(lines, current_line)
	end

	return lines
end

-- Wrap all lines in buffer to printer width
local function wrap_buffer_lines(lines, width)
	local wrapped_lines = {}
	for _, line in ipairs(lines) do
		if line == "" then
			table.insert(wrapped_lines, "")
		else
			local wrapped = wrap_text(line, width)
			for _, wline in ipairs(wrapped) do
				table.insert(wrapped_lines, wline)
			end
		end
	end
	return wrapped_lines
end

-- Send text to printer
local function print_to_printer(text, no_cut)
	local tmpfile = vim.fn.tempname()
	local f = io.open(tmpfile, "w")
	if not f then
		return false
	end
	f:write(text)
	f:close()

	local cut_flag = no_cut and "--no-cut" or ""
	-- well here I would rather not create a sub-process! Looking for updated way here
	-- Also a pure lua way would be better than a python-way. Here at least everything
	-- is containerized to a uv env.
	local cmd = {
		"sh",
		"-c",
		string.format(
			"cd '%s' && %s printer.py --vendor-id %s --product-id %s %s < '%s'",
			M.config.script_dir,
			M.config.python_cmd,
			M.config.printer_vendor_id,
			M.config.printer_product_id,
			cut_flag,
			tmpfile
		),
	}

	vim.fn.jobstart(cmd, {
		on_exit = function(_, exit_code)
			os.remove(tmpfile)
			if exit_code ~= 0 then
				vim.notify("Print error (code: " .. exit_code .. ")", vim.log.levels.ERROR)
			end
		end,
	})

	return true
end

-- Print current buffer (with word wrapping)
function M.print_buffer()
	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
	local wrapped_lines = wrap_buffer_lines(lines, M.config.line_width)
	local text = table.concat(wrapped_lines, "\n")
	print_to_printer(text, false)
	vim.notify(string.format("Printed %d lines (wrapped to %d) ✓", #lines, #wrapped_lines), vim.log.levels.INFO)
end

-- not working yet. Need to get the actual lines. If the line is 1 then the start line becomes -1
function M.print_selection()
	local start_line = vim.fn.line("'<")
	local end_line = vim.fn.line("'>")
	local lines = vim.api.nvim_buf_get_lines(0, start_line - 1, end_line, false)
	local wrapped_lines = wrap_buffer_lines(lines, M.config.line_width)
	local text = table.concat(wrapped_lines, "\n")
	print_to_printer(text, false)
	vim.notify(string.format("Printed selection (%d lines) ✓", #wrapped_lines), vim.log.levels.INFO)
end

-- Print current line
function M.print_current_line()
	local line = vim.api.nvim_get_current_line()
	local wrapped_lines = wrap_buffer_lines({ line }, M.config.line_width)
	local text = table.concat(wrapped_lines, "\n")
	print_to_printer(text, false)
	vim.notify("Printed line ✓", vim.log.levels.INFO)
end

-- Live printing mode
M.live_mode_active = false
M.live_old_colorcolumn = nil

function M.toggle_live_mode()
	if M.live_mode_active then
		M.stop_live_mode()
	else
		M.start_live_mode()
	end
end

function M.start_live_mode()
	M.live_mode_active = true

	M.live_old_colorcolumn = vim.wo.colorcolumn
	vim.wo.colorcolumn = tostring(M.config.line_width)

	vim.notify("📄 Live printing ON (48 chars/line, ESC to cut)", vim.log.levels.INFO)

	local group = vim.api.nvim_create_augroup("ReceiptPrinterLive", { clear = true })

	vim.api.nvim_create_autocmd({ "TextChangedI" }, {
		callback = function()
			M.handle_live_typing()
		end,
		group = group,
	})

	vim.api.nvim_create_autocmd({ "InsertLeave" }, {
		callback = function()
			M.cut_paper()
		end,
		group = group,
	})
end

function M.handle_live_typing()
	local current_line = vim.api.nvim_get_current_line()
	local line_num = vim.fn.line(".")

	if #current_line > M.config.line_width then
		local wrapped = wrap_text(current_line, M.config.line_width)

		if #wrapped > 1 then
			local printed_line = wrapped[1]
			print_to_printer(printed_line .. "\n", true)

			local remaining = table.concat({ unpack(wrapped, 2) }, " ")

			vim.api.nvim_buf_set_lines(0, line_num - 1, line_num, false, { printed_line })
			vim.api.nvim_buf_set_lines(0, line_num, line_num, false, { remaining })
			vim.api.nvim_win_set_cursor(0, { line_num + 1, #remaining })
		end
	end
end

function M.cut_paper()
	if not M.live_mode_active then
		return
	end

	local current_line = vim.api.nvim_get_current_line()
	if current_line ~= "" and #current_line > 0 then
		print_to_printer(current_line .. "\n\n", false)
	else
		print_to_printer("\n", false)
	end
end

function M.stop_live_mode()
	M.live_mode_active = false

	if M.live_old_colorcolumn then
		vim.wo.colorcolumn = M.live_old_colorcolumn
		M.live_old_colorcolumn = nil
	end

	vim.notify("📄 Live printing mode OFF", vim.log.levels.WARN)

	vim.api.nvim_del_augroup_by_name("ReceiptPrinterLive")
end

return M
