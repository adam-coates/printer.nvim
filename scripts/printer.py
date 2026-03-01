#!/usr/bin/env python3
"""
Live receipt printer - prints lines without cutting
"""

import argparse
import sys


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--vendor-id", default="0x04B8")
    parser.add_argument("--product-id", default="0x0E39")
    parser.add_argument("--no-cut", action="store_true", help="Do not cut paper")
    args = parser.parse_args()

    try:
        from escpos.printer import Usb

        # Convert hex strings to integers
        vendor_id = int(args.vendor_id, 16)
        product_id = int(args.product_id, 16)

        # Initialize printer
        p = Usb(vendor_id, product_id)

        # Read and print from stdin
        for line in sys.stdin:
            p.text(line)

        # Only cut if requested
        if not args.no_cut:
            p.text("\n\n")
            p.cut()

    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
