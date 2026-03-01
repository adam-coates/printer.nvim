#!/usr/bin/env python3
"""
Live receipt printer
Basic python script to accept arguments for
1. vendor-id
2. product-id
3. whether or not to cut or not

(some printers not able to cut as such should be disabled)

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

        vendor_id = int(args.vendor_id, 16)
        product_id = int(args.product_id, 16)

        p = Usb(vendor_id, product_id)

        for line in sys.stdin:
            p.text(line)

        if not args.no_cut:
            p.text("\n\n")
            p.cut()

    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
