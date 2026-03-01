# printer.nvim

A Neovim plugin for live printing to thermal receipt printers. Type and watch your text print in real-time!

## Features

- 🖨️ **Live printing mode** - prints as you type with word wrapping
- ✂️ **Auto-cut on ESC** - press escape to cut the paper
- 📏 **Visual column guide** - shows 48-character printer boundary
- 📝 **Word wrapping** - intelligently wraps long words
- 🎯 **Print buffer/selection/line** - flexible printing options

## Requirements

- Neovim 0.8+
- Python 3.8+
- USB thermal receipt printer
- `uv` or `python3` with `python-escpos[usb]` installed

## Installation

### Using [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
return {
  "adam-coates/printer.nvim",
  config = function()
    require("printer").setup({
      python_cmd = "uv run",  -- or "python3"
      printer_vendor_id = "0x04B8",   -- Your printer's vendor ID
      printer_product_id = "0x0E39",  -- Your printer's product ID
      line_width = 48,  -- Characters per line
    })

    -- Commands
    vim.api.nvim_create_user_command('PrintBuffer', require('printer').print_buffer, {})
    vim.api.nvim_create_user_command('PrintLine', require('printer').print_current_line, {})
    vim.api.nvim_create_user_command('PrintLive', require('printer').toggle_live_mode, {})

    -- Keybindings
    vim.keymap.set('n', '<leader>pb', require('printer').print_buffer, { desc = 'Print buffer' })
    vim.keymap.set('n', '<leader>pl', require('printer').print_current_line, { desc = 'Print current line' })
    vim.keymap.set('v', '<leader>pp', require('printer').print_selection, { desc = 'Print selection' })
    vim.keymap.set('n', '<leader>pL', require('printer').toggle_live_mode, { desc = 'Toggle live printing' })
  end
}
```

### Using [packer.nvim](https://github.com/wbthomason/packer.nvim)

```lua
use {
  'adam-coates/printer.nvim',
  config = function()
    require('printer').setup({
      -- your config here
    })
  end
}
```

## Setup

### Python Dependencies

Install the required Python packages in the plugin's scripts directory:

```bash
cd ~/.local/share/nvim/lazy/printer.nvim/scripts  # or wherever your plugin manager installs it
uv sync
# or
pip install python-escpos[usb] pyusb
```

### Find Your Printer IDs

```bash
lsusb | grep -i printer
# Example output: Bus 001 Device 005: ID 04b8:0e39 Seiko Epson Corp.
#                                      ^^^^:^^^^
#                                      vendor:product
```

## Usage

### Commands

- `:PrintBuffer` - Print entire buffer with word wrapping
- `:PrintLine` - Print current line with word wrapping
- `:PrintLive` - Toggle live printing mode

### Live Printing Mode

1. Run `:PrintLive` to start live mode
2. Start typing - text automatically prints when reaching 48 characters
3. Press `ESC` to cut the paper
4. Continue typing or run `:PrintLive` again to stop

### Keybindings (default)

- `<leader>pb` - Print buffer
- `<leader>pl` - Print current line
- `<leader>pp` - Print visual selection
- `<leader>pL` - Toggle live mode

## Configuration

Default configuration:

```lua
{
  python_cmd = "uv run",           -- Command to run Python
  printer_vendor_id = "0x04B8",    -- USB vendor ID (hex)
  printer_product_id = "0x0E39",   -- USB product ID (hex)
  line_width = 48,                 -- Characters per line
}
```

## Troubleshooting

### Permission Denied

Add your user to the `lp` group:

```bash
sudo usermod -a -G lp $USER
```

Or create a udev rule:

```bash
sudo nano /etc/udev/rules.d/99-printer.rules
# Add: SUBSYSTEM=="usb", ATTRS{idVendor}=="04b8", ATTRS{idProduct}=="0e39", MODE="0666"
sudo udevadm control --reload-rules
```

### Python Dependencies Not Found

Make sure `pyproject.toml` is in the scripts directory and run:

```bash
cd ~/.local/share/nvim/lazy/printer.nvim/scripts
uv sync
```

## License

MIT
